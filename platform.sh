#!/bin/sh

set -u

usage()
{
    echo "Usage: $0 <option>"
    echo ""
    echo "Display canonical platform information"
    echo "Valid options are:"
    echo "   ostype"
    echo "   machtype"
    echo "   tclsh"
    echo "   tclversion"
    echo "   tclinc"
    echo "   tcllibs"
    echo "   c++_shared_flags"
    echo "   c++_vpi_link_flags"
}

if [ $# -ne 1 ] ; then
    usage
    exit 1;
fi

## =========================
## OSTYPE

## Account for values like "linux-gnu" by removing extra fields
OSTYPE=$(echo ${OSTYPE:=$(uname -s)} | cut -d'-' -f1)
## Account for values like "Darwin10.0" by removing the version number
OSTYPE=$(echo ${OSTYPE} | grep -Eo "^[A-Za-z]+")
## Account for lowercase values like "linux" when we want "Linux"
OSTYPE=$(echo ${OSTYPE} | cut -c1 | tr a-z A-Z)$(echo $OSTYPE | cut -c2- | tr A-Z a-z)

if [ "$1" = "ostype" ] ; then
    echo ${OSTYPE}
    exit 0
fi

## =========================
## MACHTYPE

## Account for values like "x86_64-pc-linux-gnu" when all we want is
## "x86_64", "i386", etc
MACHTYPE=$(echo ${MACHTYPE:=$(uname -m)} | cut -d'-' -f1)

# If we see a BSD-style amd64 instead of x86_64, rewrite it to the more generic
# version.
if [ ${MACHTYPE} = "amd64" ] ; then
    MACHTYPE=x86_64
fi

if [ "$1" = "machtype" ] ; then
    echo ${MACHTYPE}
    exit 0
fi

## =========================
## C++ SHARED FLAGS

if [ "$1" = "c++_shared_flags" ] ; then
    if [ "${OSTYPE}" = "Darwin" ]
    then
	# macOS 12 (or XCode 14) requires an additional flag
	SWVER=`sw_vers -productVersion`
	SWVERMAJOR=$(echo ${SWVER} | cut -d'.' -f1)
	if [ "$SWVERMAJOR" -ge 12 ] ; then
	    echo "-dynamiclib -Wl,-undefined,dynamic_lookup -Wl,-no_fixup_chains"
	else
	    echo "-dynamiclib -Wl,-undefined,dynamic_lookup"
	fi
    else
	echo "-shared"
    fi
    exit 0
fi

## =========================
## C++ LINK FLAGS FOR VPI MODULES
##
## On PE/COFF targets a DLL cannot carry undefined symbols, and the
## Icarus Verilog package for MSYS2 ships the VPI implementation as a
## static library, so VPI modules must link libvpi statically. On ELF
## and Mach-O the simulator process provides the VPI symbols at load
## time, so nothing is added.

if [ "$1" = "c++_vpi_link_flags" ] ; then
    case "${OSTYPE}" in
	Cygwin)
	    # --export-all-symbols: vvp hands its callback table to the
	    # module by calling the vpip_set_callback() that the statically
	    # linked libvpi contributes; it must be exported from the DLL.
	    # --whole-archive: /INCLUDE:sym force-loads an unreferenced
	    # archive member, but once a PE shared image joins the link,
	    # ld.lld stops honoring /INCLUDE for archive members, so pull
	    # libvpi in wholesale instead (it is a small library).
	    # Everything here must be a plain static archive: linking
	    # against bdpi.dll (or any PE image whose exports include
	    # vpi_*) would create DLL imports that collide with the
	    # module's own static libvpi copies -- and lld fatals with
	    # "import symbol was replaced" if --allow-multiple-definition
	    # lets a defined symbol override an import slot. Even if that
	    # were allowed, the DLL's libvpi copy is dead weight: only the
	    # module's own copy gets initialized (vvp calls the module's
	    # exported vpip_set_callback with its routine table).
	    # -l: picks the exact static archive; a bare -lbdpi would
	    # prefer bdpi.dll from the same directory.
	    echo "-Wl,--export-all-symbols -Wl,--whole-archive -lvpi -l:libbdpi.a -Wl,--no-whole-archive"
	    ;;
	*)
	    echo ""
	    ;;
    esac
    exit 0
fi

## BDPI LINK FLAG FOR VPI MODULES
##
## On ELF/Mach-O the directc module links the BDPI helpers from the
## shared libbdpi (undefined symbols allowed in a shared image). On PE
## the BDPI helpers are pulled in statically by c++_vpi_link_flags
## (libbdpi.a), so nothing extra is needed -- and -lbdpi must NOT be
## used, as it would resolve to bdpi.dll and drag its vpi_* exports
## into the link (see above).

if [ "$1" = "c++_bdpi_link_flags" ] ; then
    case "${OSTYPE}" in
	Cygwin)
	    echo ""
	    ;;
	*)
	    echo "-lbdpi"
	    ;;
    esac
    exit 0
fi

## =========================
## Find the TCL shell command

if [ ${OSTYPE} = "Darwin" ] ; then
    # Have Makefile avoid Homebrew's install of tcl on Mac
    TCLSH=/usr/bin/tclsh
else
    TCLSH=`which tclsh`
fi

if [ "$1" = "tclsh" ] ; then
    echo ${TCLSH}
    exit 0
fi

TCL_VERSION=$(echo 'catch { puts [info tclversion]; exit 0}; exit 1' | ${TCLSH})
if [ "$1" = "tclversion" ] ; then
    echo ${TCL_VERSION}
    exit 0
fi

PKG_CONFIG=`which pkg-config`
if [ -z "${PKG_CONFIG}" ] ; then
	PKG_CONFIG='false'
fi

TCL_SUFFIX=${TCL_VERSION}
TCL_ALT_SUFFIX=$(echo ${TCL_SUFFIX} | sed 's/\.//')

## MSYS2's mingw Tcl packages install headers and import libraries
## into the toolchain's default include/lib dirs (e.g. /clang64/...),
## which pkg-config reports without -I/-L - but GHC's bundled clang
## does not search those. Cygwin callers therefore need the directory
## itself, in Windows form, as an explicit flag.
##
## Cygwin pkg-config directory lookup: the value of <var> from the
## first pc name in the list that provides one, converted via
## cygpath -m. Prints nothing (exit 1) if no pc matches.
cyg_pc_var() {
    _var=$1; shift
    for _pc in "$@" ; do
        _v=$(${PKG_CONFIG} --silence-errors --variable=${_var} ${_pc})
        if [ -n "${_v}" ] ; then
            cygpath -m ${_v}
            return 0
        fi
    done
    return 1
}

if [ "$1" = "tclinc" ] ; then
    # Avoid Homebrew's install of Tcl on Mac
    if [ ${OSTYPE} = "Darwin" ] ; then
	# no flags needed
	exit 0
    fi

    if [ ${OSTYPE} = "Cygwin" ] ; then
	INC=$(cyg_pc_var includedir tcl${TCL_SUFFIX} tcl${TCL_ALT_SUFFIX} tcl) || exit 1
	echo "-I${INC}"
	exit 0
    fi

    # Try pkg-config
    TCL_INC_FLAGS=$(${PKG_CONFIG} --silence-errors --cflags-only-I tcl${TCL_SUFFIX})
    # If pkg-config didn't work with the first prefix, try the alternative version.
    # For example, on FreeBSD, the tcl87 package installs tclsh8.7, but tcl87.pc
    if [ $? -ne 0 ] ; then
        TCL_INC_FLAGS=$(${PKG_CONFIG} --silence-errors --cflags-only-I tcl${TCL_ALT_SUFFIX})
    fi
    # The tcl package may also not have a suffix at all, e.g. on Arch Linux.
    if [ $? -ne 0 ] ; then
        TCL_INC_FLAGS=$(${PKG_CONFIG} --silence-errors --cflags-only-I tcl)
    fi
    # If pkg-config doesn't work, try some well-known locations
    if [ $? -ne 0 ] ; then
        if [ -f "/usr/local/include/tcl${TCL_SUFFIX}/tcl.h" ] ; then
	    TCL_INC_FLAGS="-I/usr/local/include/tcl${TCL_SUFFIX}"
        elif [ -f "/usr/include/tcl${TCL_SUFFIX}/tcl.h" ] ; then
	    TCL_INC_FLAGS="-I/usr/include/tcl${TCL_SUFFIX}"
	elif [ -f "/usr/include/tcl.h" ] ; then
	    TCL_INC_FLAGS=""
        else
	    exit 1
        fi
    fi
    echo ${TCL_INC_FLAGS}
    exit 0
fi

if [ "${OSTYPE}" = "Darwin" ] ; then
    LIB_SUFFIX=dylib
else
    LIB_SUFFIX=so
fi

if [ "$1" = "tcllibs" ] ; then
    # Avoid Homebrew's install of Tcl on Mac
    if [ ${OSTYPE} = "Darwin" ] ; then
	echo -ltcl${TCL_SUFFIX}
	exit 0
    fi

    # The dotless suffix (86) is also the library name suffix there,
    # which is why it is tried first.
    if [ ${OSTYPE} = "Cygwin" ] ; then
	LIBDIR=$(cyg_pc_var libdir tcl${TCL_ALT_SUFFIX} tcl${TCL_SUFFIX} tcl) || exit 1
	echo "-L${LIBDIR} -ltcl${TCL_ALT_SUFFIX} -ltclstub${TCL_ALT_SUFFIX}"
	exit 0
    fi

    # Try pkg-config
    TCL_LIB_FLAGS=`${PKG_CONFIG} --silence-errors --libs tcl${TCL_SUFFIX}`
    # If pkg-config didn't work with the first prefix, try the alternative version.
    # For example, on FreeBSD, the tcl87 package installs tclsh8.7, but tcl87.pc
    if [ $? -ne 0 ] ; then
        TCL_LIB_FLAGS=`${PKG_CONFIG} --silence-errors --libs tcl${TCL_ALT_SUFFIX}`
    fi
    # The tcl package may also not have a suffix at all, e.g. on Arch Linux.
    if [ $? -ne 0 ] ; then
        TCL_LIB_FLAGS=`${PKG_CONFIG} --silence-errors --libs tcl`
    fi

    if [ $? -eq 0 ] ; then
        echo ${TCL_LIB_FLAGS}
        exit 0
    fi

    # If pkg-config doesn't work, try some well-known locations
    for L in /usr/lib /usr/lib64 /usr/local/lib ; do
        for V in ${TCL_SUFFIX} ${TCL_ALT_SUFFIX} ; do
            if [ -f "${L}/libtcl${V}.${LIB_SUFFIX}" ] ; then
                echo -L${L} -ltcl${V}
                exit 0
            fi
        done
    done
    # If we're Linux, look for multiarch things
    if [ "${OSTYPE}" = "Linux" ] ; then
        for V in ${TCL_SUFFIX} ${TCL_ALT_SUFFIX} ; do
            if [ -f "/usr/lib/${MACHTYPE}-linux-gnu/libtcl${V}.${LIB_SUFFIX}" ] ; then
                echo -ltcl${V}
                exit 0
            fi
        done
    fi
    exit 1
fi


usage
exit 1
