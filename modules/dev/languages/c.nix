{
  den.aspects.dev.c.homeManager = { lib, pkgs, ... }: {
    home.packages =
      with pkgs;
      [
        # LLVM tooling
        (lib.hiPrio llvmPackages.clang-tools)

        # build systems
        gnumake
        cmake
        cmake-format
        ninja
        meson
        pkg-config

        # compilation database
        bear

        # static analysis
        cppcheck
      ]
      ++ lib.optionals stdenv.hostPlatform.isLinux [
        # compilers
        gcc
        (lib.setPrio 15 llvmPackages.clang)

        # debugging and tracing
        gdb
        llvmPackages.lldb
        valgrind
        strace
        ltrace
      ];
  };
}
