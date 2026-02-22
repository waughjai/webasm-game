# WebAssembly Test

This is just a test I made for making a simple interactive game in JS, using WebAssembly for almost all logic & only using JS for side-effects as needed, such as rendering to the canvas in OpenGL & registering inputs.

## Important WebAssembly memory
* Addresses 0 - 400: Sprite GFX. OpenGL pulls this in every frame & interprets every 2 32-bit words as the x & y position of each sprite, allowing for 50 sprites.
* Address 400: input. JS writes & WebAssembly reads a bit for each input.
* Addresses 404 +: These are currently used for sprite logic, but are never used by JS. Each sprite is currently 16 bytes (a 32-bit word for x & y positions & x & y velocities in subpixels).