#Automatically generate lists of sources using wildcards .
AS_SOURCES = $(wildcard kernel/core/*.asm kernel/drivers/*.asm)
C_SOURCES = $(wildcard kernel/*.cpp kernel/core/*.cpp kernel/drivers/*.cpp)
HEADERS = $(wildcard kernel/*.h kernel/core/*.h kernel/drivers/*.h)
# TODO : Make sources dep on all header files .


# Convert the *.cpp filenames to *.o to give a list of object files to build
OBJ = ${C_SOURCES:.cpp=.o}
ASOBJ = ${AS_SOURCES:.asm=.o}

all : os.iso

os.iso : kernel.img
	@if not exist iso mkdir iso 
	copy /y kernel.img iso\
	mkisofs -o $@ -V LiziOS -b 
kernel.img iso
# Run qemu to simulate booting of our code .
run : all
	qemu-system-x86_64 -monitor stdio -boot d -cdrom os.iso -m 1024M

# This is the actual disk image that the computer loads ,
# which is the combination of our compiled bootsector and kernel cat $^ > kernel.img
kernel.img : bin/bootsect.bin bin/kernel.bin
	copy/b bin\bootsect.bin + bin\kernel.bin kernel.img
	# seek=N: skip N obs-sized (default 512b) blocks at start of output
	
# This builds the binary of our kernel from two object files :
# - the kernel_entry , which jumps to main() in our kernel
# - the compiled C++ kernel
bin/kernel.bin : kernel/kernel_entry.o ${ASOBJ} ${OBJ}
	i686-elf-ld -m elf_i386 -T link.ld --oformat binary $^ -o $@

# Build our kernel object file .
%.o : %.cpp ${HEADERS}
	i686-elf-g++ -Wall -m32 -ffreestanding -fno-asynchronous-unwind-tables -fno-pie -c $< -o $@

%.o : %.asm
	nasm -f elf32 $< -o $@
# Build our kernel entry object file .
kernel/kernel_entry.o: kernel/kernel_entry.asm
	nasm $<-f elf32 -o $@

# Assemble the boot sector to raw machine code
# The -I options tells nasm where to find our useful assembly
# routines that we include in bootsect.asm
bin/%.bin : boot/%.asm
	nasm $< -f bin -o $@

# Clear away all generated files . // Change it to work on windows
clean :
	@if exist *.o del /f /q *.o
	@if exist *.bin del /f /q *.bin
	@if exist kernel.img del /f /q kernel.img
	@if exist os.iso del /f /q os.iso
	@if exist bin rmdir /s /q bin
	@if exist iso rmdir /s /q iso

# Disassemble our kernel - might be useful for debugging .
image.dis : kernel.img
	ndisasm -b 32 $< > $@
