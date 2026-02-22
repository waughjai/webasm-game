import express from 'express';

const app = express();
const port = 3000;

app.get( `/`, ( req, res ) => {
    return res.send( `<!DOCTYPE html>
<html lang="en">
    <head>
        <title>WEBASM</title>
    </head>
    <body>
        <canvas id="canvas" width="1024" height="640" />
    </body>
    <script src="index.js" type="module"></script>
</html>` );
} );

app.use( express.static( `assets` ) );

app.listen( port, () => {
	console.log( `Example app listening at http://localhost:${ port }` );
} );