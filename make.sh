rm -rf packages
make clean
make package
cp .theos/obj/*.dylib packages
make package THEOS_PACKAGE_SCHEME=roothide
make package THEOS_PACKAGE_SCHEME=rootless