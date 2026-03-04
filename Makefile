# Automatically generate lists of sources using wildcards .
AS_SOURCES = $(wildcard kernel/core/*.asm kernel/drivers/*.asm)
C_SOURCES = $(wildcard kernel/*.cpp kernel/core/*.cpp kernel/drivers/*.cpp)
HEADERS = $(wildcard kernel/*.h kernel/core/*.h kernel/drivers/*.h)
# TODO : Make sources dep on all header files .


# Convert the *.cpp filenames to *.o to give a list of object files to build
OBJ = ${C_SOURCES:.cpp=.o}
ASOBJ = ${AS_SOURCES:.asm=.o}

all : os.iso

os.iso : kernel.img
	cp $< iso
	mkisofs -o $@ -V LiziOS -b $< iso

# Run qemu to simulate booting of our code .
run : all
	qemu-system-x86_64 -monitor stdio -boot d -cdrom os.iso -m 1024M

# This is the actual disk image that the computer loads ,
# which is the combination of our compiled bootsector and kernel cat $^ > kernel.img
kernel.img : bin/bootsect.bin bin/kernel.bin
 fsutil file createnew kernel.img 1474560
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
kernel/kernel_entry.o.o : kernel/kernel_entry.asm
	nasm -f elf32 $< -o $@

# Assemble the boot sector to raw machine code
# The -I options tells nasm where to find our useful assembly
# routines that we include in bootsect.asm
bin/%.bin : boot/%.asm
	nasm $< -f bin -o $@

# Clear away all generated files . // Change it to work on windows
clean :
	rm -fr bin/*.bin bin/*.elf *.dis kernel.img iso/kernel.img os.iso
	rm -fr kernel/kernel_entry.o ${OBJ} ${ASOBJ}

# Disassemble our kernel - might be useful for debugging .
image.dis : kernel.img
	ndisasm -b 32 $< > $@