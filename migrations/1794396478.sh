echo "Install CMake for building maitri-style apps"

# The maitri-app agent skill now builds apps with CMake, Qt 6's own build
# system, as Folio does, rather than qmake6.
maitri-pkg-add cmake
