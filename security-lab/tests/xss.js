// Stored XSS check: one browser registers a player whose name is a payload, another views it.
// Exit code: 0 = secure, 1 = vulnerable, 2 = could not run.
const {chromium} = require('playwright');
const URL = 'http://localhost:5000/';

(async () => {
    const browser = await chromium.launch();
    try {
        const open = async () => {
            const page = await (await browser.newContext()).newPage();
            await page.goto(URL, {waitUntil: 'load'});
            await page.waitForFunction(() => $('#logbox').val().includes('Version'));
            return page;
        };
        const victim = await open();
        const attacker = await open();
        // Talk to the backend through the real UI, as a player would.
        await attacker.fill('#player-name-modal', '<img src=x onerror=window.pwned=1>');
        await attacker.click('#player-name-button-modal');
        await victim.waitForFunction(() => document.body.innerText.includes('onerror')
            || window.pwned || document.querySelector('img[src=x]'), null, {timeout: 10000});
        await victim.waitForTimeout(1000);
        const hit = await victim.evaluate(() =>
            Boolean(window.pwned || document.querySelector('img[src=x]')));
        console.log(`[${hit ? 'VULNERABLE' : 'SECURE'}] Player name is not rendered as HTML`);
        process.exitCode = hit ? 1 : 0;
    } finally {
        await browser.close();
    }
})().catch(e => { console.error('[ERROR]', e.message); process.exitCode = 2; });
