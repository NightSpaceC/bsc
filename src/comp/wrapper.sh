#! /usr/bin/env bash

# Find the absolute name and location of this script
#
ABSNAME="$(cd "${0%/*}"; echo $PWD)/${0##*/}"
SCRIPTNAME="${ABSNAME##*/}"
BINDIR="${ABSNAME%/*}"

# Set BLUESPECDIR based on the location
BLUESPECDIR="$(cd ${BINDIR}/../lib; echo $PWD)"
export BLUESPECDIR

# Add the dynamically-linked SAT libraries to the load path
if [ -n "$BLUESPEC_LD_LIBRARY_PATH" ] ; then
    LD_LIBRARY_PATH=${BLUESPEC_LD_LIBRARY_PATH}:${LD_LIBRARY_PATH}
    DYLD_LIBRARY_PATH=${BLUESPEC_LD_LIBRARY_PATH}:${DYLD_LIBRARY_PATH}
fi
LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:${BLUESPECDIR}/SAT
DYLD_LIBRARY_PATH=${DYLD_LIBRARY_PATH}:${BLUESPECDIR}/SAT
export LD_LIBRARY_PATH
export DYLD_LIBRARY_PATH

# On Windows the native loader ignores LD_LIBRARY_PATH; it searches
# PATH instead. Put the SAT DLLs (stp, yices and their deps, installed
# to lib/SAT) on it. No effect on POSIX.
#
# Ask platform.sh for the platform, so the test here matches the one
# used for the build. It lives at the top of the source tree, two
# levels up from the wrapper.
if [ "$("$(cd "${BINDIR}"/../..; echo "${PWD}")"/platform.sh ostype)" == Cygwin ] ; then
    # Native Windows executables cannot open MSYS-style paths (/d/...), and
    # the MSYS runtime only converts PATH across exec, not arbitrary
    # environment variables. bsc/bluetcl derive their -p library search
    # paths from BLUESPECDIR. Pass a mixed Windows-style path (cygpath -m)
    # through as an argument to exec, not as an environment variable:
    # a Windows-style PATH entry breaks the MSYS DLL search (libstp2win.dll
    # et al. go missing), while an argument is forwarded verbatim.
    # Keep the SAT DLL directory on PATH in POSIX form: the MSYS runtime
    # converts it correctly when exec'ing the native executable.
    export PATH=${BLUESPECDIR}/SAT:${PATH}
    EXEC=(/usr/bin/env BLUESPECDIR="$(cygpath -m "$BLUESPECDIR")")
else
    EXEC=()
fi

# Determine the actual executable to run
BLUESPECEXEC=${BINDIR}/core/${SCRIPTNAME}

if [ ! -x "$BLUESPECEXEC" ] ; then
    echo "Error Bluespec executable not found: ${BLUESPECEXEC}"
    exit 1;
fi

exec "${EXEC[@]}" $BLUESPECEXEC "$@"
