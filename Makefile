# debug build flags
#KBUILD_EXTRA_CFLAGS = "-DCONFIG_SND_DEBUG=1 -DMYSOUNDDEBUGFULL -DAPPLE_PINSENSE_FIXUP -DAPPLE_CODECS -DCONFIG_SND_HDA_RECONFIG=1 -Wno-unused-variable -Wno-unused-function"
# normal build flags
KBUILD_EXTRA_CFLAGS = "-DAPPLE_PINSENSE_FIXUP -DAPPLE_CODECS -DCONFIG_SND_HDA_RECONFIG=1 -Wno-unused-variable -Wno-unused-function"
# internal mike only build flags
#KBUILD_EXTRA_CFLAGS = "-DINTERNAL_MIKE_ONLY -DAPPLE_PINSENSE_FIXUP -DAPPLE_CODECS -DCONFIG_SND_HDA_RECONFIG=1 -Wno-unused-variable -Wno-unused-function"


ifdef KERNELRELEASE
	KERNELDIR := /lib/modules/$(KERNELRELEASE)
else
	KERNELDIR := /lib/modules/$(shell uname -r)
endif

KERNELBUILD := $(KERNELDIR)/build

# Kernels built with gcc-15 (e.g. mainline 6.18.x via the mainline tool) cannot
# be compiled against with the distribution gcc-13: kbuild adds
# -fmin-function-alignment=16, which only gcc >= 15 accepts, and the mainline
# header tree records CC=gcc-15 in its Makefile. gcc-15 also emits the .base64
# assembler directive, which the distribution binutils (2.42) does not support.
# The linuxbrew toolchain provides a matching compiler/assembler pair; use it
# automatically when the target kernel was built with gcc-15. CC must be passed
# on the make command line (an exported environment CC is ignored by kbuild).
BREW_PREFIX ?= /home/linuxbrew/.linuxbrew
KERNEL_GCC := $(shell grep -m1 '^CONFIG_CC_VERSION_TEXT=' $(KERNELBUILD)/.config 2>/dev/null | grep -oE 'gcc-[0-9]+' | head -n1)
ifeq ($(KERNEL_GCC),gcc-15)
TOOLCHAIN_CC := $(BREW_PREFIX)/opt/gcc@15/bin/gcc-15
CFLAGS_MODULE += -B$(BREW_PREFIX)/bin
endif
ifeq ($(TOOLCHAIN_CC),)
CC_OPT :=
else
CC_OPT := CC=$(TOOLCHAIN_CC)
endif

MOD_CFLAGS := $(KBUILD_EXTRA_CFLAGS) $(CFLAGS_MODULE)

all:
	make -C $(KERNELBUILD) $(CC_OPT) CFLAGS_MODULE=$(MOD_CFLAGS) M=$(shell pwd)/build/hda modules

clean:
	make -C $(KERNELBUILD) $(CC_OPT) M=$(shell pwd)/build/hda clean

install:
	make INSTALL_MOD_DIR=updates -C $(KERNELBUILD) $(CC_OPT) CFLAGS_MODULE=$(MOD_CFLAGS) M=$(shell pwd)/build/hda CONFIG_MODULE_SIG_ALL=n modules_install
	depmod -a
