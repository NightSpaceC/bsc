#!/usr/bin/env bash

if [ "${BREW_UPDATE}" != "false" ]; then
    brew update
fi

# ccache is not required to build bsc, but we use it in build.yml to improve
# the build performance by caching C++ obj files across multiple builds.
brew install \
  autoconf \
  bison \
  ccache \
  cmake \
  flex \
  gperf \
  icarus-verilog \
  pkg-config

# brew's bison and flex are keg-only: put them (and cmake) on the PATH
# for the steps of this job. STP, now built with CMake, needs all three.
echo "$(brew --prefix)/opt/bison/bin" >> $GITHUB_PATH
echo "$(brew --prefix)/opt/flex/bin" >> $GITHUB_PATH
echo "$(brew --prefix)/opt/cmake/bin" >> $GITHUB_PATH
