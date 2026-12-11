import 'dart:ffi';

bool get constrainedSearchDevice => Abi.current() == Abi.androidArm;
