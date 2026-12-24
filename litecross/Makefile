
OUTPUT = $(CURDIR)/output

BINUTILS_SRCDIR = BINUTILS_SRCDIR_not_set
GCC_SRCDIR = GCC_SRCDIR_not_set
MUSL_SRCDIR = MUSL_SRCDIR_not_set
MOLD_SRCDIR = MOLD_SRCDIR_not_set
ZLIB_SRCDIR = ZLIB_SRCDIR_not_set

COMMON_CONFIG =
BINUTILS_CONFIG =
GCC_CONFIG =
GCC_CONFIG_FOR_TARGET =

XGCC_DIR = ../obj_gcc/gcc
XGCC = $(XGCC_DIR)/xgcc -B $(XGCC_DIR)

-include config.mak

ifneq ($(LIBTOOL),)
LIBTOOL_ARG = LIBTOOL=$(LIBTOOL)
endif

MAKE += MULTILIB_OSDIRNAMES=
MAKE += INFO_DEPS= infodir=
MAKE += ac_cv_prog_lex_root=lex.yy
MAKE += MAKEINFO=false

FULL_BINUTILS_CONFIG = --prefix= --libdir=/lib --target=$(TARGET) --with-sysroot=$(SYSROOT) \
	$(COMMON_CONFIG) \
	$(BINUTILS_CONFIG)

FULL_GCC_CONFIG = --prefix= --libdir=/lib --target=$(TARGET) --with-sysroot=$(SYSROOT) \
	$(COMMON_CONFIG) \
	$(GCC_CONFIG) \
	$(GCC_CONFIG_FOR_TARGET)

FULL_MUSL_CONFIG = --prefix= --host=$(TARGET) \
	$(MUSL_CONFIG)

ifneq ($(NATIVE),)
HOST:=$(TARGET)
endif

ifeq ($(BUILD),)
GUESS = $(shell cd $(GCC_SRCDIR) && ./config.guess)
TARGET_CANON = $(shell cd $(GCC_SRCDIR) && ./config.sub $(TARGET))
BUILD = $(GUESS)$(if $(subst $(TARGET_CANON),,$(GUESS)),,xx)
endif

ifeq ($(HOST),)
SYSROOT = /$(TARGET)
FULL_BINUTILS_CONFIG += --build=$(BUILD) --host=$(BUILD)
FULL_GCC_CONFIG += --with-build-sysroot=$(CURDIR)/obj_sysroot \
	AR_FOR_TARGET=$(PWD)/obj_binutils/binutils/ar \
	AS_FOR_TARGET=$(PWD)/obj_binutils/gas/as-new \
	LD_FOR_TARGET=$(PWD)/obj_binutils/ld/ld-new \
	NM_FOR_TARGET=$(PWD)/obj_binutils/binutils/nm-new \
	OBJCOPY_FOR_TARGET=$(PWD)/obj_binutils/binutils/objcopy \
	OBJDUMP_FOR_TARGET=$(PWD)/obj_binutils/binutils/objdump \
	RANLIB_FOR_TARGET=$(PWD)/obj_binutils/binutils/ranlib \
	READELF_FOR_TARGET=$(PWD)/obj_binutils/binutils/readelf \
	STRIP_FOR_TARGET=$(PWD)/obj_binutils/binutils/strip-new \
	--build=$(BUILD) --host=$(BUILD) \
	# end
FULL_MUSL_CONFIG += CC="$(XGCC)" LIBCC="../obj_gcc/$(TARGET)/libgcc/libgcc.a"
MUSL_VARS = AR=../obj_binutils/binutils/ar RANLIB=../obj_binutils/binutils/ranlib
obj_musl/.lc_configured: | obj_gcc/gcc/.lc_built
obj_musl/.lc_built: | obj_gcc/$(TARGET)/libgcc/libgcc.a
obj_gcc/gcc/.lc_built: | obj_sysroot/usr obj_sysroot/lib32 obj_sysroot/lib64 obj_sysroot/include
obj_gcc/.lc_built: | obj_sysroot/.lc_libs obj_sysroot/.lc_headers
obj_gcc/.lc_configured: obj_binutils/.lc_built
else
SYSROOT = /
FULL_BINUTILS_CONFIG += --build=$(BUILD) --host=$(HOST)
FULL_GCC_CONFIG += --build=$(BUILD) --host=$(HOST)
MUSL_VARS =
endif

ifeq ($(TARGET),)

all:
	@echo TARGET must be set.
	@exit 1

install: all

else

all: musl gcc binutils

install: install-musl install-gcc install-binutils

musl: obj_musl/.lc_built

toolchain: gcc binutils

install-toolchain: install-gcc install-binutils

gcc: obj_gcc/.lc_built

binutils: obj_binutils/.lc_built

.PHONY: all musl toolchain install-musl install-toolchain clean

src_binutils: | $(BINUTILS_SRCDIR)
	ln -sf $(BINUTILS_SRCDIR) $@

src_gcc_base: | $(GCC_SRCDIR)
	ln -sf $(GCC_SRCDIR) $@

src_musl: | $(MUSL_SRCDIR)
	ln -sf $(MUSL_SRCDIR) $@

ifneq ($(GMP_SRCDIR),)
src_gcc: src_gmp
src_gmp: | $(GMP_SRCDIR)
	ln -sf "$(GMP_SRCDIR)" $@
endif

ifneq ($(MPC_SRCDIR),)
src_gcc: src_mpc
src_mpc: | $(MPC_SRCDIR)
	ln -sf "$(MPC_SRCDIR)" $@
endif

ifneq ($(MPFR_SRCDIR),)
src_gcc: src_mpfr
src_mpfr: | $(MPFR_SRCDIR)
	ln -sf "$(MPFR_SRCDIR)" $@
endif

ifneq ($(ISL_SRCDIR),)
src_gcc: src_isl
src_isl: | $(ISL_SRCDIR)
	ln -sf "$(ISL_SRCDIR)" $@
endif

src_gcc: src_gcc_base
	rm -rf $@ $@.tmp
	mkdir $@.tmp
	cd $@.tmp && ln -sf ../src_gcc_base/* .
	$(if $(GMP_SRCDIR),cd $@.tmp && ln -sf ../src_gmp gmp)
	$(if $(MPC_SRCDIR),cd $@.tmp && ln -sf ../src_mpc mpc)
	$(if $(MPFR_SRCDIR),cd $@.tmp && ln -sf ../src_mpfr mpfr)
	$(if $(ISL_SRCDIR),cd $@.tmp && ln -sf ../src_isl isl)
	mv $@.tmp $@

obj_%:
	mkdir -p $@

obj_sysroot/include:
	mkdir -p $@

obj_sysroot/usr: | obj_sysroot
	ln -sf . $@

obj_sysroot/lib32: | obj_sysroot
	ln -sf lib $@

obj_sysroot/lib64: | obj_sysroot
	ln -sf lib $@

obj_binutils/.lc_configured: | obj_binutils src_binutils
	cd obj_binutils && ../src_binutils/configure $(FULL_BINUTILS_CONFIG)
	touch $@

obj_binutils/.lc_built: | obj_binutils/.lc_configured
	cd obj_binutils && $(MAKE) MAKE="$(MAKE) $(LIBTOOL_ARG)" all
	touch $@

obj_gcc/.lc_configured: | obj_gcc src_gcc
	cd obj_gcc && ../src_gcc/configure $(FULL_GCC_CONFIG)
	touch $@

obj_gcc/gcc/.lc_built: | obj_gcc/.lc_configured
	cd obj_gcc && $(MAKE) MAKE="$(MAKE) $(LIBTOOL_ARG)" all-gcc
	touch $@

obj_musl/.lc_configured: | obj_musl src_musl
	cd obj_musl && ../src_musl/configure $(FULL_MUSL_CONFIG)
	touch $@

obj_sysroot/.lc_headers: | obj_musl/.lc_configured obj_sysroot
	cd obj_musl && $(MAKE) DESTDIR=$(CURDIR)/obj_sysroot install-headers
	touch $@

obj_gcc/$(TARGET)/libgcc/libgcc.a: | obj_sysroot/.lc_headers
	cd obj_gcc && $(MAKE) MAKE="$(MAKE) enable_shared=no $(LIBTOOL_ARG)" all-target-libgcc

obj_musl/.lc_built: | obj_musl/.lc_configured
	cd obj_musl && $(MAKE) $(MUSL_VARS)
	touch $@

obj_sysroot/.lc_libs: | obj_musl/.lc_built
	cd obj_musl && $(MAKE) $(MUSL_VARS) DESTDIR=$(CURDIR)/obj_sysroot install
	touch $@

obj_gcc/.lc_built: | obj_gcc/.lc_configured obj_gcc/gcc/.lc_built
	cd obj_gcc && $(MAKE) MAKE="$(MAKE) $(LIBTOOL_ARG)"
	touch $@

install-musl: | obj_musl/.lc_built
	cd obj_musl && $(MAKE) $(MUSL_VARS) DESTDIR=$(DESTDIR)$(OUTPUT)$(SYSROOT) install

install-binutils: | obj_binutils/.lc_built
	cd obj_binutils && $(MAKE) MAKE="$(MAKE) $(LIBTOOL_ARG)" DESTDIR=$(DESTDIR)$(OUTPUT) install

install-gcc: | obj_gcc/.lc_built
	cd obj_gcc && $(MAKE) MAKE="$(MAKE) $(LIBTOOL_ARG)" DESTDIR=$(DESTDIR)$(OUTPUT) install
	ln -sf $(TARGET)-gcc $(DESTDIR)$(OUTPUT)/bin/$(TARGET)-cc

# Mold linker - conditionally built when MOLD_SRCDIR is provided
#
# mold v3+ is written in Rust and built with Cargo (Rust >= 1.95 and a C compiler
# are required). The CMake options and the oneTBB dependency are gone; mimalloc,
# zstd, BLAKE3 and zlib-rs are bundled.
# Default Cargo features build mold for all targets (replaces MOLD_TARGETS).
ifneq ($(MOLD_SRCDIR),MOLD_SRCDIR_not_set)

all: mold
install: install-mold

mold: obj_mold/.lc_built

.PHONY: mold install-mold

mold_src: | $(MOLD_SRCDIR)
	ln -sf $(MOLD_SRCDIR) $@

# Build artifacts go to obj_mold/target so the shared source tree stays clean;
# install-mold.sh reads CARGO_TARGET_DIR to find them.
# CFLAGS are picked up by the cc crate for the C parts (mimalloc, zstd, BLAKE3,
# lto-message.c and mold-wrapper.so, which mold-elf's build.rs compiles with the C compiler).
MOLD_CARGO_TARGET_DIR = $(CURDIR)/obj_mold/target
MOLD_CARGO_ENV = \
	CARGO_TARGET_DIR="$(MOLD_CARGO_TARGET_DIR)" \
	CFLAGS="$(OPTIMIZATION_FLAGS) $(SECURITY_FLAGS)"

# Link the mold executable statically. These flags are passed via `cargo rustc`
# so they apply only to the final binary (overriding -crt-static in mold's .cargo/config.toml):
# putting +crt-static in RUSTFLAGS would also hit proc-macro dependencies,
# which cannot be built static on musl hosts.
# -static/--static/-pthread are dropped because rustc chooses the static-pie mode itself.
MOLD_STATIC_RUSTFLAGS = -C target-feature=+crt-static -C strip=symbols \
	$(foreach f,$(filter-out -static --static -pthread,$(LINKER_FLAGS)),-C link-arg=$(f))

# Building mold (default features = all targets) also builds mold-elf,
# whose build.rs compiles mold-wrapper.so for embedding into the binary.
obj_mold/.lc_built: | obj_mold mold_src
	cd mold_src && $(MOLD_CARGO_ENV) cargo rustc --release --locked -p mold --bin mold -- $(MOLD_STATIC_RUSTFLAGS)
	touch $@

# mold-wrapper.so is embedded in the mold executable (mold >= 3.1.0), and install-mold.sh
# uses a relative symlink for libexec/mold/ld so the installed toolchain stays relocatable.
install-mold: | obj_mold/.lc_built
	cd mold_src && CARGO_TARGET_DIR="$(MOLD_CARGO_TARGET_DIR)" PREFIX="$(OUTPUT)" DESTDIR="$(DESTDIR)" ./install-mold.sh
	ln -sf mold $(DESTDIR)$(OUTPUT)/bin/$(TARGET)-ld.mold

endif

# Zlib - conditionally built when ZLIB_SRCDIR is provided
ifneq ($(ZLIB_SRCDIR),ZLIB_SRCDIR_not_set)

obj_binutils/.lc_configured: | obj_zlib/.lc_built
obj_gcc/.lc_configured: | obj_zlib/.lc_built

all: zlib
install: install-zlib

zlib: obj_zlib/.lc_built

.PHONY: zlib install-zlib

zlib_src: | $(ZLIB_SRCDIR)
	ln -sf $(ZLIB_SRCDIR) $@

obj_zlib/.lc_configured: | obj_zlib zlib_src
	cd obj_zlib && \
	../zlib_src/configure \
		--prefix="$(CURDIR)/obj_zlib/staged" \
		--static
	touch $@

obj_zlib/.lc_built: | obj_zlib/.lc_configured
	cd obj_zlib && $(MAKE) install
	touch $@

install-zlib: | obj_zlib/.lc_built

BINUTILS_CONFIG += --with-system-zlib
GCC_CONFIG += --with-system-zlib

export LDFLAGS += -L$(CURDIR)/obj_zlib/staged/lib
export CPPFLAGS += -I$(CURDIR)/obj_zlib/staged/include

endif

ifneq ($(LINUX_SRCDIR),)
TARGET_ARCH = $(firstword $(subst -, ,$(TARGET)))
TARGET_ARCH_MANGLED = $(patsubst or1k,openrisc,$(patsubst i%86,x86,$(patsubst aarch64%,arm64%,$(TARGET_ARCH))))
LINUX_ARCH_LIST = $(sort $(notdir $(wildcard $(LINUX_SRCDIR)/arch/*)))
LINUX_ARCH = $(lastword $(foreach a,$(LINUX_ARCH_LIST),$(if $(filter $(a)%,$(TARGET_ARCH_MANGLED)),$(a))))
ifneq ($(LINUX_ARCH),)
all: kernel-headers
install: install-kernel-headers
kernel-headers: | obj_kernel_headers/.lc_built
src_kernel_headers: | $(LINUX_SRCDIR)
	ln -sf "$(LINUX_SRCDIR)" $@
obj_kernel_headers/.lc_built: | src_kernel_headers
	mkdir -p $(CURDIR)/obj_kernel_headers/staged
	cd src_kernel_headers && $(MAKE) ARCH=$(LINUX_ARCH) O=$(CURDIR)/obj_kernel_headers INSTALL_HDR_PATH=$(CURDIR)/obj_kernel_headers/staged headers_install
	find obj_kernel_headers/staged/include '(' -name .install -o -name ..install.cmd ')' -exec rm {} +
	touch $@
install-kernel-headers: | obj_kernel_headers/.lc_built
	mkdir -p $(DESTDIR)$(OUTPUT)$(SYSROOT)/include
	cp -R obj_kernel_headers/staged/include/* $(DESTDIR)$(OUTPUT)$(SYSROOT)/include
endif
endif

endif

clean:
	rm -rf src_* obj_*
