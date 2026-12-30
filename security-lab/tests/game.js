// Smoke test: two players register, pick teams and play one throw through the real UI.
// Exit code: 0 = works, 2 = broken.
const {chromium} = require('playwright');

(async () => {
    const browser = await chromium.launch();
    const errors = [];
    const join = async name => {
        const page = await (await browser.newContext()).newPage();
        page.on('dialog', d => d.accept());
        page.on('response', r => r.status() >= 400 && errors.push(`${r.status()} ${r.url()}`));
        // The lab has no videos, so playback errors are expected.
        page.on('pageerror', e => e.message.includes('no supported sources') || errors.push(e.message));
        await page.goto('http://localhost:5000/');
        await page.waitForFunction(() => $('#logbox').val().includes('Version'));
        await page.fill('#player-name-modal', name);
        await page.press('#player-name-modal', 'Enter');
        await page.waitForSelector('#new-player-modal', {state: 'hidden'});
        return page;
    };
    try {
        const tag = Date.now() % 100000;
        const names = [`Jürgen${tag}`, `Zoë${tag}`];
        const pages = [await join(names[0]), await join(names[1])];
        const [first] = pages;
        for (const [i, side] of ['a', 'b'].entries()) {
            const row = first.locator('#spectatorarea > *', {hasText: names[i]});
            await row.locator('[data-toggle=dropdown]').click();
            await row.locator(`.switchteam${side}button`).click();
            await first.locator(`#team${side}area`, {hasText: names[i]}).waitFor();
        }
        await first.click('#resetbutton');
        await Promise.any(pages.map(p => p.click('#softthrowbutton', {timeout: 5000})));
        await first.waitForFunction(() => $('#logbox').val().includes('ist mit werfen dran'), null, {timeout: 15000});
        if (errors.length) throw new Error(errors.join('; '));
        console.log('[OK] A round can be played through the UI');
    } finally {
        await browser.close();
    }
})().catch(e => { console.error('[ERROR]', e.message); process.exitCode = 2; });
