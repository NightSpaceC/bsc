PWD:=$(shell pwd)
TOP:=$(PWD)/../..

include $(TOP)/platform.mk

INSTALL ?= install

PREFIX?=$(TOP)/inst
INSTALLDIR=$(PREFIX)/lib/VPI

.PHONY:	all
all: install

# -------------------------

# These get copied to the inst/lib/VPI area
HEADERS = bdpi.h vpi_user.h

# -------------------------

CFLAGS += -Wall \
	-Wmissing-prototypes \
	-Wpointer-arith \
	-Wshadow \
	-Wcast-qual \
	-Werror \
	-Wno-shadow \
	-g \
	-std=c99 \
	-fPIC \
# vpi_user.h fails this check
#	-Wstrict-prototypes

COPT ?= -O3
CDEBUG ?=
CFLAGS += $(PROF) $(COPT) $(CDEBUG)

ifeq ($(OSTYPE), Darwin)
# for Mac OS X, declare that the binary is dynamic and undefined references
# will be looked up later when the library is linked
LIBBDPI=libbdpi.dylib
LDFLAGS = -dynamiclib -Wl,-install_name,@rpath/$(LIBBDPI),-undefined,dynamic_lookup
else ifeq ($(OSTYPE), Cygwin)
# PE targets (Windows): the linker (lld) does not accept the ELF-only
# -soname, and a soname is meaningless for a DLL. Also, PE does not
# allow a shared library to carry undefined symbols, so link the VPI
# implementations statically from Icarus Verilog's libvpi (the
# simulator provides them at load time on ELF).
LIBBDPI=bdpi.dll
# PE DLLs only export explicitly dllexport'ed symbols; export everything
# (nothing links against this DLL anymore, but keep it useful as a
# standalone BDPI library).
LDFLAGS = -shared -Wl,--export-all-symbols $(VPI_LIBFLAGS)
# libvpi ships with the simulator (MSYS2: mingw-w64-*-iverilog)
VPI_LIBFLAGS = -lvpi
# The directc_*.dll must NOT link against bdpi.dll: the DLL's export
# table carries vpi_*/vpip_* from its own static libvpi copy, and those
# imports would collide with the module's own static libvpi (which is
# the copy that vvp initializes via vpip_set_callback). Provide a plain
# static archive instead.
LIBBDPI_STATIC=libbdpi.a
else
LIBBDPI=libbdpi.so
LDFLAGS = -shared -Wl,-soname,$(LIBBDPI)
endif

vpath %.c ../

%.o:%.c
	$(CC) -E -MM $< > $*.p
	cp $*.p $*.d; \
	sed -e 's/#.*//' -e 's/^[^:]*: *//' -e 's/ *\\$$//' \
	    -e '/^$$/ d' -e 's/$$/ :/' < $*.p >> $*.d; \
	rm -f $*.p
	$(CC) $(CFLAGS) -c -o $@ $<

# -------------------------

$(LIBBDPI): libbdpi.o
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $<

$(LIBBDPI_STATIC): libbdpi.o
	$(AR) cr $@ $<

# Static check of the header files before releasing them.
# The output goes to the null device; on Windows, the native CC cannot
# write to the POSIX /dev/null path, so use the native NUL device.
ifeq ($(OSTYPE), Cygwin)
DEVNULL = NUL
else
DEVNULL = /dev/null
endif
.PHONY: test-headers
test-headers:
	$(RM) test_hdr.c
	for hdr in $(HEADERS); do \
          echo "#include \"$$hdr\"" >> test_hdr.c ; \
	done
	$(CC) -c -o $(DEVNULL) test_hdr.c

# On PE targets, install a copy of the DLL into inst/bin: when the
# simulator loads the directc_*.dll (which imports bdpi.dll), Windows
# resolves the dependent DLL from PATH, not from -L directories. The
# testsuite (and typical setups) put inst/bin on PATH.
ifeq ($(OSTYPE), Cygwin)
INSTALL_TARGETS = $(HEADERS) $(LIBBDPI) $(LIBBDPI_STATIC)
else
INSTALL_TARGETS = $(HEADERS) $(LIBBDPI)
endif

.PHONY: install
install: $(INSTALL_TARGETS) test-headers
	$(INSTALL) -m 755 -d $(INSTALLDIR)
	$(INSTALL) -m 644 $(INSTALL_TARGETS) $(INSTALLDIR)
ifeq ($(OSTYPE), Cygwin)
	$(INSTALL) -m 755 -d $(PREFIX)/bin
	$(INSTALL) -m 644 $(LIBBDPI) $(PREFIX)/bin
endif

.PHONY: clean
clean:
	$(RM) test_hdr.c
	$(RM) *.o *.d $(LIBBDPI) $(LIBBDPI_STATIC)

.PHONY: full_clean
full_clean: clean

TAGS:	*.h *.c
	etags *.h *.c

# include dependency information
DEPEND_OBJS = libbdpi.o

-include $(DEPEND_OBJS:.o=.d)

# -------------------------
