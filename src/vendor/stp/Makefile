TOP=../../..
include $(TOP)/platform.mk

PREFIX?=$(TOP)/inst

.PHONY: all install clean full_clean

ifeq ($(STP_STUB),)
SRC = src
else
SRC = src_stub
endif

#
# Upstream STP is built with CMake. The 2.x C API that BSC's Haskell
# FFI speaks is provided by libstp2 (src/lib/Compat2), which links the
# 3.x engine library libstp; both modes of this Makefile install a
# libstp2, so BSC links -lstp2 unconditionally (see
# src/comp/Makefile).
#
# ABC is required and built from the pin recorded in
# src/cmake/FindABC.cmake; CryptoMiniSat is switched off explicitly
# (it would add a build-time download and a GMP dependency for no
# benefit to BSC); CaDiCaL and the other optional backends stay at
# their upstream defaults. mimalloc stays off (system allocator), as
# before. Dependencies STP fetches itself are cached in the deps/
# directory below, so a rebuild does not re-download them.
#
STP_SRC_DIR = $(CURDIR)/$(SRC)
STP_BUILD_DIR = $(CURDIR)/build
STP_INSTALL_DIR = $(CURDIR)/stp-inst
STP_DEP_DIR = $(CURDIR)/deps

## On Windows, the paths above come out in POSIX form (/d/BSC/...) and the
## native CMake cannot resolve them. Normalize with cygpath -m (the MSYS
## tools below accept drive-letter paths, so no conversion back is needed).
ifeq ($(OSTYPE), Cygwin)
  to_native = $(shell cygpath -m "$(1)" 2>/dev/null || echo "$(1)")
  STP_SRC_DIR := $(call to_native,$(STP_SRC_DIR))
  STP_BUILD_DIR := $(call to_native,$(STP_BUILD_DIR))
  STP_INSTALL_DIR := $(call to_native,$(STP_INSTALL_DIR))
  STP_DEP_DIR := $(call to_native,$(STP_DEP_DIR))
endif

all: install

install:
ifeq ($(STP_STUB),)
	$(MAKE) install-stp
else
	$(MAKE) -C src_stub install
endif
	$(call LINKDIR,HaskellIfc,include_hs)
	install -m 755 -d $(PREFIX)/lib/SAT
	cp -a lib/$(STP_LIB_GLOB) $(PREFIX)/lib/SAT/

clean:
	rm -rf build stp-inst lib include include_hs

full_clean:
	rm -rf build stp-inst deps lib include include_hs

ifeq ($(OSTYPE), Darwin)
STP_LIB_GLOB = libstp*.dylib*
else ifeq ($(OSTYPE), Cygwin)
STP_LIB_GLOB = libstp*.dll*
else
STP_LIB_GLOB = libstp*.so*
endif

.PHONY: install-stp
install-stp:
	cmake -S $(STP_SRC_DIR) -B $(STP_BUILD_DIR) \
		-DCMAKE_BUILD_TYPE=Release \
		-DBUILD_SHARED_LIBS=ON \
		-DUSE_CRYPTOMINISAT=OFF \
		-DSTP_ALLOCATOR=system \
		-DENABLE_AUTO_DOWNLOAD=ON \
		-DSTP_DEP_DIR=$(STP_DEP_DIR) \
		-DCMAKE_INSTALL_PREFIX=$(STP_INSTALL_DIR)
	cmake --build $(STP_BUILD_DIR) --config Release
	cmake --install $(STP_BUILD_DIR) --config Release
	mkdir -p lib include
	cp -a $(STP_INSTALL_DIR)/lib/$(STP_LIB_GLOB) lib/
	install -m 644 $(STP_INSTALL_DIR)/include/stp/c_interface.h include/stp_c_interface.h
