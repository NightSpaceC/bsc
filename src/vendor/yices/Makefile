TOP=../../..
include $(TOP)/platform.mk

PREFIX?=$(TOP)/inst

.PHONY: all clean full_clean install

# The directory that the Yices sources live in.
VERSION = v2.8

# Install the newest shared-library file and recreate the shorter
# soname symlinks (e.g. libyices.so.2.8 -> libyices.so.2.8.0, then
# libyices.so.2 -> libyices.so.2.8, ...), because the linker records
# the soname of the library in the binaries that link against it.
# The name is computed in the shell, after the Yices build has run,
# so that upgrading Yices only requires updating the submodule.
define install_soname
libreal=$$(cd lib && ls $(1)* 2>/dev/null | sort | tail -1); \
install -m 644 lib/$$libreal $(PREFIX)/lib/SAT/$$libreal; \
cd $(PREFIX)/lib/SAT && \
cur="$$libreal" && \
for i in 1 2 3 4; do \
	case "$$cur" in libyices.so) break ;; esac; \
	base=$$(echo "$$cur" | sed 's/\.[^.]*$$//'); \
	ln -fsn "$$cur" "$$base"; \
	cur="$$base"; \
done
endef

all: install

install:
	$(MAKE) -C $(VERSION) install
	$(call LINKDIR,$(VERSION)/lib,lib)
	$(call LINKDIR,$(VERSION)/include_hs,include_hs)
	install -m 755 -d $(PREFIX)/lib/SAT
ifeq ($(OSTYPE), Darwin)
	$(call install_soname,libyices.2.dylib)
else ifeq ($(OSTYPE), Linux)
	$(call install_soname,libyices.so)
else
	# On mingw the autotools install lives at $(VERSION)/yices2-inst, and
	# puts the DLL in bin/ (next to yices.exe) and only the static and
	# import libraries in lib/ -- copying lib/*.dll alone installs
	# nothing loadable. (libyices.dll's own libgmp-10.dll dependency
	# is satisfied from the MSYS2 toolchain directory via PATH, like
	# other mingw runtime DLLs.)
	cp -a $(VERSION)/yices2-inst/lib/*.dll.a $(PREFIX)/lib/SAT/ 2>/dev/null || true
	cp -a $(VERSION)/yices2-inst/bin/*.dll $(PREFIX)/lib/SAT/ 2>/dev/null || true
endif

clean:
	$(MAKE) -C $(VERSION) clean

full_clean:
	$(MAKE) -C $(VERSION) full_clean
	rm -rf include lib include_hs
