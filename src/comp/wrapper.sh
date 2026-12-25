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
    export PATH=${BLUESPECDIR}/SAT:${PATH}
    EXEC=(/usr/bin/env)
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
