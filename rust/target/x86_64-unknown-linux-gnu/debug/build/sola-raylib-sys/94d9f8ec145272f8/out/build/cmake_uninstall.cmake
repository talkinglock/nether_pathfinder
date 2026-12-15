if(NOT EXISTS "/mnt/l/Dev/nether_pathfinder/rust/target/x86_64-unknown-linux-gnu/debug/build/sola-raylib-sys/94d9f8ec145272f8/out/build/install_manifest.txt")
  message(FATAL_ERROR "Cannot find install manifest: /mnt/l/Dev/nether_pathfinder/rust/target/x86_64-unknown-linux-gnu/debug/build/sola-raylib-sys/94d9f8ec145272f8/out/build/install_manifest.txt")
endif()

file(READ "/mnt/l/Dev/nether_pathfinder/rust/target/x86_64-unknown-linux-gnu/debug/build/sola-raylib-sys/94d9f8ec145272f8/out/build/install_manifest.txt" files)
string(REGEX REPLACE "\n" ";" files "${files}")
foreach(file ${files})
  message(STATUS "Uninstalling $ENV{DESTDIR}${file}")
  if(IS_SYMLINK "$ENV{DESTDIR}${file}" OR EXISTS "$ENV{DESTDIR}${file}")
    exec_program(
      "/usr/bin/cmake" ARGS "-E remove \"$ENV{DESTDIR}${file}\""
      OUTPUT_VARIABLE rm_out
      RETURN_VALUE rm_retval
      )
    if(NOT "${rm_retval}" STREQUAL 0)
      message(FATAL_ERROR "Problem when removing $ENV{DESTDIR}${file}")
    endif()
  else(IS_SYMLINK "$ENV{DESTDIR}${file}" OR EXISTS "$ENV{DESTDIR}${file}")
    message(STATUS "File $ENV{DESTDIR}${file} does not exist.")
  endif()
endforeach()
