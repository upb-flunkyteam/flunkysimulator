const express = require('express');
const path = require('path');
const PORT = process.env.PORT || 5000;

let app = express();

app.set('view engine', 'pug');

app.set('views', path.join(__dirname, 'views'));

app.get('/', (req, res) => {
    res.render('homepage');
});


app.get('/env', (req, res) => {
    res.json({"BACKEND_URL": process.env.BACKEND_URL});
});

app.use(express.static(path.join(__dirname, 'public')));

// browser libraries, served straight from their npm packages
app.use('/lib/jquery', express.static(path.join(__dirname, 'node_modules/jquery/dist')));
app.use('/lib/bootstrap', express.static(path.join(__dirname, 'node_modules/bootstrap/dist')));
app.use('/lib/bootstrap-toggle', express.static(path.join(__dirname, 'node_modules/bootstrap-toggle')));

app.listen(PORT, () => console.log(`Listening on ${PORT}`));
