# The release archives need glibc 2.39 or newer. Homebrew installs its own glibc on an older
# system, but the archives' programs start with the system's.
class SystemGlibcRequirement < Requirement
  fatal true

  MINIMUM = "2.39".freeze

  satisfy(build_env: false) { OS::Linux::Glibc.system_version >= MINIMUM }

  def display_s
    "glibc >= #{MINIMUM}"
  end

  def message
    <<~EOS
      correxxt needs glibc #{MINIMUM} or newer (Ubuntu 24.04, Debian 13).
      This system has glibc #{OS::Linux::Glibc.system_version}. Build correxxt from source instead:
        https://github.com/antiguru/correxxt/blob/main/docs/user-guide.md
    EOS
  end
end

class Correxxt < Formula
  TARGET = on_system_conditional(macos: "aarch64-apple-darwin", linux: "x86_64-unknown-linux-gnu").freeze

  desc "Interpreter for Open Object Rexx (ooRexx) programs"
  homepage "https://github.com/antiguru/correxxt"
  # PLACEHOLDER: there is no release 0.0.0, and the two sums of zeros match no file.
  # `scripts/update-formula.sh` fills in a release's version and sums and drops this comment.
  url "https://github.com/antiguru/correxxt/releases/download/v0.0.0/correxxt-v0.0.0-#{TARGET}.tar.gz"
  sha256 on_system_conditional(
    macos: "0000000000000000000000000000000000000000000000000000000000000000",
    linux: "0000000000000000000000000000000000000000000000000000000000000000",
  )
  license any_of: ["MIT", "Apache-2.0"]

  on_macos do
    depends_on arch: :arm64
    depends_on macos: :sequoia
  end

  on_linux do
    depends_on arch: :x86_64
    depends_on SystemGlibcRequirement
  end

  conflicts_with "regina-rexx", because: "both install `rexx` and `rxqueue` binaries"

  # Keeps the `@rpath` names the macOS libraries were linked with, so that Homebrew changes no
  # file of the archive and has nothing to sign again.
  preserve_rpath

  def install
    # The archive is laid out as a prefix, and the programs find their libraries in ../lib.
    prefix.install Dir["*"]
  end

  test do
    assert_match "correxxt #{version}", shell_output("#{bin}/rexx -v")

    (testpath/"hello.rex").write <<~REXX
      parse arg who
      say "Hello," who
    REXX
    assert_equal "Hello, Homebrew\n", shell_output("#{bin}/rexx hello.rex Homebrew")

    # A native extension built against the installed headers, loaded from the working directory.
    (testpath/"brewtest.cpp").write <<~CPP
      #include <oorexxapi.h>

      RexxRoutine1(int, twice, int, number) { return 2 * number; }

      RexxRoutineEntry routines[] = {
          REXX_TYPED_ROUTINE(twice, twice),
          REXX_LAST_ROUTINE()
      };

      RexxPackageEntry brewtest_package_entry = {
          STANDARD_PACKAGE_HEADER
          REXX_INTERPRETER_4_0_0, "brewtest", "1.0", NULL, NULL, routines, NULL
      };

      OOREXX_GET_PACKAGE(brewtest)
    CPP
    (testpath/"native.rex").write <<~REXX
      say twice(21)
      ::routine twice external "LIBRARY brewtest twice"
    REXX
    system ENV.cxx, "-shared", "-fPIC", "-I#{include}", "-I#{include}/platform/unix",
           "-o", shared_library("libbrewtest"), "brewtest.cpp"
    assert_equal "42\n", shell_output("#{bin}/rexx native.rex")
  end
end
