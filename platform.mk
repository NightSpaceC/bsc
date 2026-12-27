## This Makefile fragment can be included in Makefiles throughout this repo
## to ensure that the following variables have canonical values:
##
##   MACHTYPE = x86_64, i386, i486, i586, i686
##   OSTYPE = Linux, Darwin
##
## It can also add values for the following variables:
##
##   CFLAGS
##   CXXFLAGS
##
## It requires the following variables be set:
##
##   TOP = the location of this Makefile at the top of the repo

## --------------------
## Setup MACHTYPE

MACHTYPE = $(shell $(TOP)/platform.sh machtype)
export MACHTYPE

ifneq ($(MACHTYPE), $(findstring $(MACHTYPE), x86_64 i386 i486 i586 i686 ppc64le aarch64 arm64 armv7l))
$(error MACHTYPE environment not recognized: $(MACHTYPE))
endif

## --------------------
## Setup OSTYPE

OSTYPE = $(shell env -u OSTYPE $(TOP)/platform.sh ostype)
export OSTYPE

ifneq ($(OSTYPE), $(findstring $(OSTYPE), Linux Darwin Freebsd Cygwin))
$(error OSTYPE environment not recognized: $(OSTYPE))
endif

## --------------------
## Create a link (or, on Windows, a copy) to a directory
##
## MSYS2's ln -s copies by default (native symlinks additionally need
## MSYS=winsymlinks:native and privileges), which makes ln-based
## directory links non-idempotent: on the next install the destination
## already exists as a real directory and ln fails. Under OSTYPE
## Cygwin, LINKDIR makes an explicit, idempotent directory copy
## instead; a copied include/lib tree works just as well for the GHC
## and compiler/linker flags that consume it. Usage:
##     $(call LINKDIR,<target>,<link name>)
ifeq ($(OSTYPE), Cygwin)
# cp -aT would preserve the source's timestamps, and GHC then sees a
# freshly copied source as older than objects compiled from an earlier
# (stale) copy of the same tree -- skipping the recompile entirely.
# Copy without -a so the new copy gets a fresh mtime.
LINKDIR = rm -rf $(2) && cp -RT $(1) $(2)
else
LINKDIR = ln -fsn $(1) $(2)
endif

## --------------------
## Setup common C/C++ flags

ifeq ($(MACHTYPE), $(findstring $(MACHTYPE), i386 i486 i586 i686))
# Set -m32 to be sure that CC is generating 32-bit
CFLAGS ?= -m32
CXXFLAGS ?= -m32
else
ifeq ($(MACHTYPE), $(findstring $(MACHTYPE), x86_64))
# Set -m64 to be sure that CC is generating 64-bit
CFLAGS ?= -m64
CXXFLAGS ?= -m64
else
ifeq ($(MACHTYPE), $(findstring $(MACHTYPE), ppc64le aarch64 arm64 armv7l))
else
$(error MACHTYPE environment not recognized: $(MACHTYPE))
endif
endif
endif
export CFLAGS
export CXXFLAGS

## --------------------
## Set up the TCL shell and include paths

ifneq ($(WANT_TCL),)

TCLSH = $(shell $(TOP)/platform.sh tclsh)
ifeq ($(TCLSH), )
$(error Unable to find tclsh)
endif
$(info Using tclsh: $(TCLSH))

# Check that the Tcl version is supported
# and produce a list of defines
# (that can be preceded with -D or -optc-D when passed to CC or GHC)
#
TCL_VERSION = $(shell $(TOP)/platform.sh tclversion)
ifeq ($(TCL_VERSION),8.5)
TCL_DEFS=TCL85
else
ifeq ($(TCL_VERSION),8.6)
TCL_DEFS=
else
ifeq ($(TCL_VERSION),9.0)
TCL_DEFS=TCL9
else
$(error Unsupported Tcl version: $(TCL_VERSION)
endif
endif
endif
$(info Tcl version: $(TCL_VERSION))
$(info Using Tcl defines: $(TCL_DEFS))

TCL_INC_FLAGS = $(shell $(TOP)/platform.sh tclinc 2> /dev/null || echo fail)
ifeq ($(TCL_INC_FLAGS), fail)
$(error Unable to find tcl include directory)
endif
$(info Using tcl include flags: $(TCL_INC_FLAGS))

TCL_LIB_FLAGS = $(shell $(TOP)/platform.sh tcllibs 2> /dev/null || echo fail)
ifeq ($(TCL_LIB_FLAGS), fail)
$(error Unable to find tcl library flags)
endif
$(info Using tcl library flags: $(TCL_LIB_FLAGS))

endif

## --------------------
## GHC package environment
##
## The Haskell libraries that BSC needs (see INSTALL.md) are installed
## with "cabal install --lib ... --package-env .", which records them in
## a package-environment file named .ghc.environment.<arch>-<ghc-version>
## at the top of the repo. If such a file exists (or GHC_ENVIRONMENT
## points at one), pass it to GHC with -package-env. Otherwise the
## libraries were installed into a package database (e.g. globally) and
## no extra flags are needed.

GHC_ENVIRONMENT ?= $(firstword $(wildcard $(TOP)/.ghc.environment.*))

## On Windows, $(PWD)/.. (hence $(TOP)) can come out in POSIX form (e.g.
## /d/BSC/...) depending on the invoking shell, and the native GHC cannot
## resolve such paths -- with -package-env the environment file is silently
## not loaded, which makes the package checks fail. Normalize with cygpath
## -m. (Unix targets do not have cygpath and need no conversion.)
ifeq ($(OSTYPE), Cygwin)
  GHC_ENVIRONMENT := $(shell cygpath -m "$(GHC_ENVIRONMENT)" 2>/dev/null || echo "$(GHC_ENVIRONMENT)")
endif

ifneq ($(GHC_ENVIRONMENT),)
  GHCENVFLAGS = -package-env $(GHC_ENVIRONMENT)
else
  GHCENVFLAGS =
endif
