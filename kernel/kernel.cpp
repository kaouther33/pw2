#include "core/ktypes.h"
#include "core/portio.h"
#include "core/interrupts.h" // Needed to init IDT
#include "core/pic.h"        // Needed to init PIC

#include "drivers/keyboard.h"

using namespace PortIO;

extern "C" int kmain() 
{
    // --- 1. Initialize the Interrupt Descriptor Table (IDT) ---
    // Without this, the CPU has no map of where to jump when an interrupt occurs.
    InterruptManager::init();
    
    // --- 2. Initialize and Remap the PIC ---
    // By default, hardware IRQs 0-7 clash with CPU Exceptions 0-7 (like Divide by Zero).
    // We mask them all and remap them to 32-47 to avoid this conflict.
    PIC::remap(32, 40);

    // --- 3. Initialize Drivers ---
    // Registers the keyboard handler and unmasks its IRQ1.
    Keyboard::init();

    // --- 4. Global Interrupt Enable (STI) ---
    // The CPU starts with interrupts disabled (CLI) (In switch_to_pm.asm). 
    // Even if the PIC sends a signal, the CPU ignores it until we say "Action!".
    enable_interrupts();

    // --- 5. Kernel ---
    // Our MMIO Screen address
    volatile char* video_memory = (char*)0xb8000;

    // Some character to get from the keyboard
    char c;

    // Clear screen (Just filling up the screen with spaces)
    for(int i = 0; i < 80*25*2; i+=2) {
        video_memory[i] = ' ';
        video_memory[i+1] = 0x0f;
    }

    // An infinite loop where we get_char from keyboad and print it on screen.
    while(1) 
    {
        // This is a blocking call. It will halt the CPU until an interrupt fires.
        c = Keyboard::get_char();
        
        // Print 'X' (or the actual character)
        video_memory[0] = c;
        video_memory[1] = 0x0A; // Light Green on Black
    }
    return 0;
}