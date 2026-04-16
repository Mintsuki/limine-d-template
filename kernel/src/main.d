static import limine;

// Set the base revision to 6, this is recommended as this is the latest
// base revision described by the Limine boot protocol specification.
// See specification for further info.

@(limine.used) @(limine.section(".limine_requests"))
__gshared ulong[3] limineBaseRevision = limine.baseRevision(6);

// The Limine requests can be placed anywhere, but it is important that
// the compiler does not optimise them away, so, usually, they should
// be made __gshared and marked with the "used" attribute as done here.

@(limine.used) @(limine.section(".limine_requests"))
__gshared limine.FramebufferRequest framebufferRequest;

// Finally, define the start and end markers for the Limine requests.
// These can also be moved anywhere, to any .d file, as seen fit.

@(limine.used) @(limine.section(".limine_requests_start"))
__gshared ulong[4] limineRequestsStartMarker = limine.requestsStartMarker;

@(limine.used) @(limine.section(".limine_requests_end"))
__gshared ulong[2] limineRequestsEndMarker = limine.requestsEndMarker;

// Halt and catch fire function.
noreturn hcf() {
    while (true) {
        version (X86_64) {
            asm { "hlt"; }
        } else version (AArch64) {
            asm { "wfi"; }
        } else version (RISCV64) {
            asm { "wfi"; }
        } else version (LoongArch64) {
            asm { "idle 0"; }
        }
    }
    assert(false);
}

// The following will be our kernel's entry point.
// If renaming kmain() to something else, make sure to change the
// linker script accordingly.
extern (C) void kmain() {
    // Ensure the bootloader actually understands our base revision (see spec).
    if (!limine.baseRevisionSupported(limineBaseRevision)) {
        hcf();
    }

    // Ensure we got a framebuffer.
    if (framebufferRequest.response is null
     || framebufferRequest.response.framebufferCount < 1) {
        hcf();
    }

    // Fetch the first framebuffer.
    limine.Framebuffer* framebuffer = framebufferRequest.response.framebuffers[0];

    // Print a nice pattern to screen as an example.
    // Note: we assume the framebuffer model is RGB with 32-bit pixels.
    auto fbPtr = cast(uint*) framebuffer.address;
    for (ulong y = 0; y < framebuffer.height; y++) {
        for (ulong x = 0; x < framebuffer.width; x++) {
            uint nX = cast(uint)(x * 255 / framebuffer.width);
            uint nY = cast(uint)(y * 255 / framebuffer.height);
            fbPtr[y * (framebuffer.pitch / 4) + x] = (nY << 8) | nX;
        }
    }

    // We're done, just hang...
    hcf();
}
