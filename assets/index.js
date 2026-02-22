import Matrix from './matrix.js';

document.addEventListener( `DOMContentLoaded`, init );

function init() {
    const importObject = {
        console,
    };
    WebAssembly.instantiateStreaming( fetch( `index.wasm` ), importObject ).then(
        results => {
            main( results.instance.exports );
        },
    );
}

const canvasWidth = 512;
const canvasHeight = 320;
const aspectRatio = canvasWidth / canvasHeight;

function randInt( min, max ) {
    return Math.floor( Math.random() * ( max - min + 1 ) ) + min;
}

function main( engine ) {
    const { held, init, memory, released, update } = engine;

    init( randInt( -( Math.pow( 2, 32 ) / 2 ), ( Math.pow( 2, 32 ) / 2 ) - 1 ) );

    const canvas = document.getElementById( `canvas` );
    const ctx = canvas.getContext( `webgl2` );

    const vertexShaderCode = `#version 300 es

        in vec2 a_vertice;
        in vec2 a_position;

        uniform mat4 u_model;

        void main() {
            float transx = -1.0 + ( 4.0 + a_position.x ) / ${ canvasWidth / 2 }.0;
            float transy = 1.0 - ( 4.0 + a_position.y ) / ${ canvasHeight / 2 }.0;
            mat4 trans = mat4(
                1, 0, 0, 0,
                0, 1, 0, 0,
                0, 0, 1, 0,
                transx, transy, 0, 1
            );
            gl_Position = trans * u_model * vec4( a_vertice, 1.0, 1.0 );
        }
    `;
    
    const fragmentShaderCode = `#version 300 es

		precision mediump float;

        out vec4 o_color;

        void main() {
            o_color = vec4( 1.0, 0.0, 0.0, 1.0 );
        }
    `;

    const program = createProgram( ctx, vertexShaderCode, fragmentShaderCode );
    ctx.useProgram( program );

    const vertices = new Float32Array( [
        -1.0, -1.0,
        -1.0,  1.0,
         1.0,  1.0,
         1.0, -1.0,
    ] );

    const indices = new Uint16Array( [ 0, 1, 2, 2, 0, 3 ] );

    const vao = ctx.createVertexArray();
    if ( ! vao) {
        throw new Error( `Failed to create VAO` );
    }
    ctx.bindVertexArray( vao );
    const vbo = ctx.createBuffer();
    ctx.bindBuffer( ctx.ARRAY_BUFFER, vbo );
    ctx.bufferData( ctx.ARRAY_BUFFER, vertices, ctx.STATIC_DRAW );
    const ebo = ctx.createBuffer();
    ctx.bindBuffer( ctx.ELEMENT_ARRAY_BUFFER, ebo );
    ctx.bufferData( ctx.ELEMENT_ARRAY_BUFFER, indices, ctx.STATIC_DRAW );
    const verticeAttributeLocation = ctx.getAttribLocation( program, `a_vertice` );
    ctx.enableVertexAttribArray( verticeAttributeLocation );
    ctx.vertexAttribPointer( verticeAttributeLocation, 2, ctx.FLOAT, false, 8, 0 );

    const instanceVbo = ctx.createBuffer();
    if ( ! instanceVbo) {
        throw new Error( `Failed to create instance VBO` );
    }
    ctx.bindBuffer( ctx.ARRAY_BUFFER, instanceVbo );
    const spriteInstances = new Int32Array( memory.buffer.slice( 0, 200 ) );
    ctx.bufferData( ctx.ARRAY_BUFFER, spriteInstances, ctx.STATIC_DRAW );

    const positionAttribLocation = ctx.getAttribLocation( program, 'a_position' );
    ctx.enableVertexAttribArray( positionAttribLocation );
    ctx.vertexAttribPointer( positionAttribLocation, 2, ctx.UNSIGNED_INT, false, 0, 0 );
    ctx.vertexAttribDivisor( positionAttribLocation, 1 );

    const globalModel = Matrix.createIdentity()
        .scale( 8 / canvasWidth, 8 / canvasHeight )
        .getList();
    const modelUniformLocation = ctx.getUniformLocation( program, `u_model` );
    ctx.uniformMatrix4fv( modelUniformLocation, false, globalModel );

    held( 1 );
    released( 1 );

    const tick = () => {
        update();

        ctx.bindBuffer( ctx.ARRAY_BUFFER, instanceVbo );
        const spriteInstances = new Int32Array( memory.buffer.slice( 0, 200 ) );
        window.spriteInstances = spriteInstances;
        window.memory32 = new Int32Array( memory.buffer );
        window.memory = new Int8Array( memory.buffer );
        ctx.bufferData( ctx.ARRAY_BUFFER, spriteInstances, ctx.STATIC_DRAW );

        ctx.clearColor( 0, 0, 0, 1 );
        ctx.clear( ctx.DEPTH_BUFFER_BIT | ctx.COLOR_BUFFER_BIT );

        ctx.bindVertexArray( vao );
        ctx.drawElementsInstanced( ctx.TRIANGLES, indices.length, ctx.UNSIGNED_SHORT, 0, spriteInstances.length / 2 );

        window.requestAnimationFrame( tick );
    }
    window.requestAnimationFrame( tick );

    window.addEventListener( `keydown`, e => {
        held( getKeyValue( e.key ) );
    } );

    window.addEventListener( `keyup`, e => {
        released( getKeyValue( e.key ) );
    } );
}

function getKeyValue( key ) {
    switch ( key ) {
        case ( `ArrowRight` ):
            return 1;
        case ( `ArrowLeft` ):
            return 2;
        case ( `ArrowDown` ):
            return 4;
        case ( `ArrowUp` ):
            return 8;
        default:
            return 0;
    }
}

function createProgram( ctx, vertexShaderCode, fragmentShaderCode ) {
    const program = ctx.createProgram();

    const vertexShader = compileShader( ctx, vertexShaderCode, ctx.VERTEX_SHADER );
    if ( ! vertexShader ) {
        throw new Error( `Failed to compile vertex shader.` );
    }
    const fragmentShader = compileShader( ctx, fragmentShaderCode, ctx.FRAGMENT_SHADER );
    if ( ! fragmentShader ) {
        throw new Error( `Failed to compile fragment shader.` );
    }

    ctx.attachShader( program, vertexShader );
    ctx.attachShader( program, fragmentShader );

    ctx.linkProgram( program );

    if ( ! ctx.getProgramParameter( program, ctx.LINK_STATUS ) ) {
        throw new Error( `Error linking shader program: ${ ctx.getProgramInfoLog( program ) }` );
    }

    return program;
}

function compileShader( ctx, code, type ) {
    const shader = ctx.createShader( type );
    ctx.shaderSource( shader, code );
    ctx.compileShader( shader );

    if ( ! ctx.getShaderParameter( shader, ctx.COMPILE_STATUS ) ) {
        throw new Error( `Error compiling shader: ${ ctx.getShaderInfoLog( shader ) }` );
    }

    return shader;
}
