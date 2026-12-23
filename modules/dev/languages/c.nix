{
  den.aspects.dev.c.homeManager = { pkgs, ... }: {
    home.packages =
      with pkgs;
      [
        # compiler and LLVM tooling
        (lib.setPrio 15 llvmPackages.clang)
        (lib.hiPrio llvmPackages.clang-tools)

        # build systems
        gnumake
        cmake
        ninja
        meson
        pkg-config

        # compilation database
        bear

        # static analysis
        cppcheck

        # debugging
        llvmPackages.lldb
      ]
      ++ lib.optionals stdenv.hostPlatform.isLinux [
        gcc
        gdb
        valgrind
        strace
        ltrace
      ];
  };
}
