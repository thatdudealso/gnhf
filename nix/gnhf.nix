{
  lib,
  stdenv,
  nodejs,
  pnpm_11,
  pnpmConfigHook,
  fetchPnpmDeps,
  makeWrapper,
  src,
}:

let
  packageJson = lib.importJSON ../package.json;
  pnpm = pnpm_11;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "gnhf";
  inherit (packageJson) version;
  inherit src;

  nativeBuildInputs = [
    nodejs
    pnpm
    pnpmConfigHook
    makeWrapper
  ];

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    inherit pnpm;
    fetcherVersion = 4;
    hash = "sha256-kQHYvZ8LNHGw1pPuTnOTUn26yUY8TmgA0+BO2+cSvLY=";
  };

  buildPhase = ''
    runHook preBuild
    pnpm run build
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/gnhf/node_modules"
    cp -r dist package.json skills LICENSE README.md "$out/lib/gnhf/"

    # Runtime imports left external by tsdown (commander, js-yaml). Copy from the
    # pnpm virtual store so argparse (js-yaml's dep) is included without network.
    cp -rL node_modules/commander "$out/lib/gnhf/node_modules/"
    cp -rL node_modules/js-yaml "$out/lib/gnhf/node_modules/"
    cp -rL node_modules/.pnpm/js-yaml@*/node_modules/argparse "$out/lib/gnhf/node_modules/"

    makeWrapper ${lib.getExe nodejs} "$out/bin/gnhf" \
      --add-flags "$out/lib/gnhf/dist/cli.mjs"

    runHook postInstall
  '';

  doInstallCheck = true;

  installCheckPhase = ''
    runHook preInstallCheck
    HOME="$(mktemp -d)" "$out/bin/gnhf" --help >/dev/null
    runHook postInstallCheck
  '';

  meta = {
    description = packageJson.description;
    homepage = "https://github.com/kunchenguid/gnhf";
    changelog = "https://github.com/kunchenguid/gnhf/blob/main/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "gnhf";
    platforms = lib.platforms.unix;
  };
})
