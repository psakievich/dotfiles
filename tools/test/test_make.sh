#!/bin/bash
# Check the tools Makefile's build -> buildcache -> deploy plan with `make -n`
# and a mock spack, and exercise `make link` for real. Does not need spack.

set -euo pipefail

TOOLS="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
unset DOT_BUILD_ROOT DOT_RUNTIME_ROOT SPACK_ROOT BUILDCACHE ENV_TEMPLATE CONFIG_ROOT

pass() { echo "  PASS: $1"; }
fail() { echo "  FAIL: $1"; echo "$OUT"; exit 1; }
has() { echo "$OUT" | grep -qF -- "$1"; }

MOCK="$T/mock-spack"
mkdir -p "$MOCK/bin"
printf '#!/bin/sh\necho "mock-spack $*"\n' > "$MOCK/bin/spack"
chmod +x "$MOCK/bin/spack"

B="$T/scratch" R="$T/runtime"
mk() { make --no-print-directory -C "$TOOLS" DOT_BUILD_ROOT="$B" DOT_RUNTIME_ROOT="$R" "$@" 2>&1; }

echo "=== tools Makefile ==="

OUT=$(mk -n all SPACK_ROOT="$MOCK") || fail "make -n all failed"
has "$MOCK/bin/spack -C $TOOLS/configs/common -C $TOOLS/configs/build env create -d $B/env $TOOLS/spack.yaml" \
  && pass "build env created from tools/spack.yaml under DOT_BUILD_ROOT" || fail "build env"
has "-e $B/env concretize" && has "-e $B/env install" \
  && has "buildcache push --unsigned --update-index $B/buildcache" \
  && pass "concretize, install, push to DOT_BUILD_ROOT/buildcache" || fail "build stage"
has "configs/runtime -e $B/deploy concretize" \
  && has "install --use-buildcache only" && has "> $R/load.sh.tmp" \
  && pass "deploy installs from the buildcache only into DOT_RUNTIME_ROOT" || fail "deploy stage"

touch "$T/other.yaml"
OUT=$(mk -n build SPACK_ROOT="$MOCK" ENV_TEMPLATE="$T/other.yaml" BUILDCACHE="$T/bc") || true
has "env create -d $B/env $T/other.yaml" && has "--update-index $T/bc" \
  && pass "ENV_TEMPLATE and BUILDCACHE can be overridden" || fail "overrides"

OUT=$(SPACK_ROOT=/from/setup-env mk print-SPACK_ROOT)
[ "$OUT" = "$B/spack" ] && pass "exported SPACK_ROOT is ignored" || fail "exported SPACK_ROOT"

# Spack unsets *_ROOT variables in build processes, so config scopes must not use them
OUT=$(grep -rnE --include="*.yaml" '\$\{?[A-Za-z_]*_ROOT\b' "$TOOLS/configs" || true)
[ -z "$OUT" ] && pass "config scopes avoid *_ROOT variables" || fail "config uses a *_ROOT variable"
OUT=$(mk print-DOTSPACK_BUILD; mk print-DOTSPACK_RUNTIME)
[ "$OUT" = "$B"$'\n'"$R" ] && pass "DOTSPACK_BUILD/RUNTIME follow the roots" || fail "DOTSPACK_*"

# sspack takes its locations from the Makefile (the mock spack sits at the
# default SPACK_ROOT, since make ignores an exported SPACK_ROOT)
S="$T/sspack-build"
mkdir -p "$S/spack/bin" && cp "$MOCK/bin/spack" "$S/spack/bin/"
OUT=$(DOT_BUILD_ROOT="$S" "$TOOLS/sspack" find)
has "mock-spack -C $TOOLS/configs/common -C $TOOLS/configs/build find" \
  && pass "sspack uses the Makefile's spack and configs" || fail "sspack defaults"
OUT=$(DOT_BUILD_ROOT="$S" CONFIG_ROOT="$T/cfg" "$TOOLS/sspack" --runtime find)
has "mock-spack -C $T/cfg/common -C $T/cfg/runtime find" \
  && pass "sspack follows CONFIG_ROOT" || fail "sspack CONFIG_ROOT"

# load.sh must not depend on the shell that deploys: a mock spack whose
# `env activate --sh` behaves like spack's (moves the view to the front of
# PATH, starts an unset CMAKE_PREFIX_PATH), run where the view is already first
D="$T/deploy"
mkdir -p "$D/spack/bin" "$D/build/env"
cat > "$D/spack/bin/spack" <<'EOF'
#!/bin/sh
case "$*" in
  *"env activate --sh"*)
    v="$DOTSPACK_RUNTIME/view"
    p=$(printf %s "$PATH" | tr : '\n' | grep -vxF "$v/bin" | paste -sd: -)
    echo "export PATH=$v/bin:$p;"
    echo "export CMAKE_PREFIX_PATH=$v${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH};"
    echo "export SPACK_ENV=/somewhere;" ;;
esac
EOF
chmod +x "$D/spack/bin/spack"
touch -t 200001010000 "$T/tmpl.yaml"
touch "$D/build/env/spack.yaml" "$D/build/env/spack.lock" "$D/build/env/.cached"
OUT=$(PATH="$R/view/bin:$PATH" CMAKE_PREFIX_PATH=/from/shell \
  mk deploy DOT_BUILD_ROOT="$D/build" ENV_TEMPLATE="$T/tmpl.yaml" SPACK_ROOT="$D/spack") \
  || fail "make deploy with a mock spack"
OUT=$(cat "$R/load.sh")
has "export PATH=$R/view/bin\"\${PATH:+:\$PATH}\"" \
  && pass "load.sh prepends view/bin even when deployed from a loaded shell" || fail "load.sh PATH"
has "export CMAKE_PREFIX_PATH=$R/view\"\${CMAKE_PREFIX_PATH:+:\$CMAKE_PREFIX_PATH}\"" \
  && ! has /from/shell && ! has SPACK_ENV \
  && pass "load.sh prepends to path lists and holds nothing from the deploying shell" || fail "load.sh contents"

# load.sh is its own step: when only its generator is newer, nothing is reinstalled
touch -t 200001010000 "$D/build/env/spack.yaml" "$D/build/env/spack.lock" "$D/build/env/.cached"
touch -t 200001020000 "$D/build/deploy/.deployed"
touch -t 200001030000 "$R/load.sh"
OUT=$(mk -n deploy DOT_BUILD_ROOT="$D/build" ENV_TEMPLATE="$T/tmpl.yaml" SPACK_ROOT="$D/spack")
has "env activate --sh $D/build/deploy" && ! has "install --use-buildcache" && ! has "env create" \
  && pass "a newer load.sh generator rewrites only load.sh" || fail "load.sh step"
rm -rf "$R"

# the deploy env's manifest uses `include: [<lock>]`, not deprecated include_concrete
OUT=$(cat "$D/build/deploy/spack.yaml")
has "  - '$D/build/env/spack.lock'" && has "view: '$R/view'" && has "url: '$D/build/buildcache'" \
  && ! has include_concrete \
  && pass "deploy manifest includes the build lock, view and buildcache" || fail "deploy manifest"

OUT=$(mk -n deps)
has "git clone --depth 1 --branch develop https://github.com/spack/spack $B/spack" \
  && pass "deps clones spack into DOT_BUILD_ROOT" || fail "deps"

OUT=$(mk gc SPACK_ROOT="$MOCK"; echo "rc=$?") || true
has "nothing is deployed" && pass "gc refuses when nothing is deployed" || fail "gc guard"

OUT=$(mk link LINK="$T/env.sh") && [ "$(readlink "$T/env.sh")" = "$R/load.sh" ] \
  && pass "link symlinks LINK to load.sh" || fail "link"
OUT=$(mk link LINK="$T/env.sh" DOT_RUNTIME_ROOT="$T/rt2") && [ "$(readlink "$T/env.sh")" = "$T/rt2/load.sh" ] \
  && pass "link replaces an existing symlink" || fail "link replace"
echo mine > "$T/own.sh"
OUT=$(mk link LINK="$T/own.sh"; echo "rc=$?") || true
has "not a symlink" && [ "$(cat "$T/own.sh")" = mine ] \
  && pass "link leaves a regular file alone" || fail "link regular file"

echo ""
echo "=== All tools Makefile tests passed ==="
