"""Unit tests for tool version wildcard resolution."""

load("@bazel_skylib//lib:partial.bzl", "partial")
load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//toolchains/private:cmake_versions.bzl", "CMAKE_BIN_SRCS", "CMAKE_BIN_WILDCARDS", "CMAKE_SRC_SRCS")

def _cmake_wildcard_keys_test_impl(ctx):
    env = unittest.begin(ctx)

    # A representative kept series exposes both the exact-latest and wildcard.
    asserts.true(env, "3.19.x" in CMAKE_SRC_SRCS, "expected 3.19.x wildcard key")
    asserts.true(env, "3.19.8" in CMAKE_SRC_SRCS, "expected 3.19.8 exact key")

    # Wildcard and exact-latest point at the same entry.
    asserts.equals(env, CMAKE_SRC_SRCS["3.19.8"], CMAKE_SRC_SRCS["3.19.x"])

    # A dropped non-latest patch is absent (hard-fail at lookup time).
    asserts.false(env, "3.19.4" in CMAKE_SRC_SRCS, "3.19.4 should be dropped")

    return unittest.end(env)

def _cmake_4_series_test_impl(ctx):
    env = unittest.begin(ctx)

    # Every 4.x series from 4.1 to 4.5 ships a prebuilt and a source entry for
    # its latest patch, and a wildcard to it.
    for wildcard, latest in [
        ("4.1.x", "4.1.6"),
        ("4.2.x", "4.2.8"),
        ("4.3.x", "4.3.6"),
        ("4.4.x", "4.4.5"),
        ("4.5.x", "4.5.1"),
    ]:
        asserts.equals(env, latest, CMAKE_BIN_WILDCARDS[wildcard])
        asserts.true(env, latest in CMAKE_BIN_SRCS, "expected prebuilt {}".format(latest))
        asserts.true(env, latest in CMAKE_SRC_SRCS, "expected source {}".format(latest))
        asserts.equals(env, CMAKE_SRC_SRCS[latest], CMAKE_SRC_SRCS[wildcard])

    return unittest.end(env)

cmake_wildcard_keys_test = unittest.make(_cmake_wildcard_keys_test_impl)
cmake_4_series_test = unittest.make(_cmake_4_series_test_impl)

def version_resolution_test_suite(name):
    unittest.suite(
        name,
        partial.make(cmake_wildcard_keys_test, size = "small"),
        partial.make(cmake_4_series_test, size = "small"),
    )
