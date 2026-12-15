"""Unit tests for tool version wildcard resolution."""

load("@bazel_skylib//lib:partial.bzl", "partial")
load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//toolchains/private:cmake_versions.bzl", "CMAKE_BIN_SRCS", "CMAKE_SRC_SRCS")
load("//toolchains/private:ninja_versions.bzl", "NINJA_BIN_SRCS")
load("//foreign_cc/private/framework/toolchains:mappings.bzl", "TOOLCHAIN_MAPPINGS")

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

cmake_wildcard_keys_test = unittest.make(_cmake_wildcard_keys_test_impl)

def _binary_constraints_are_not_aliases_test_impl(ctx):
    env = unittest.begin(ctx)

    # A toolchain() that names an alias is analyzed once per configuration, so
    # the constraints must name the constraint_value targets.
    aliases = ["@platforms//os:macos", "@platforms//cpu:arm", "@platforms//cpu:arm64"]
    for tool, srcs in (("cmake", CMAKE_BIN_SRCS), ("ninja", NINJA_BIN_SRCS)):
        for version, platforms in srcs.items():
            for platform, spec in platforms.items():
                for constraint in spec.constraints:
                    asserts.false(env, constraint in aliases, "{} {} {}: {} is an alias".format(tool, version, platform, constraint))
    for mapping in TOOLCHAIN_MAPPINGS:
        for constraint in mapping.exec_compatible_with:
            asserts.false(env, constraint in aliases, "{}: {} is an alias".format(mapping.repo_name, constraint))

    return unittest.end(env)

binary_constraints_are_not_aliases_test = unittest.make(_binary_constraints_are_not_aliases_test_impl)

def version_resolution_test_suite(name):
    unittest.suite(
        name,
        partial.make(cmake_wildcard_keys_test, size = "small"),
        partial.make(binary_constraints_are_not_aliases_test, size = "small"),
    )
