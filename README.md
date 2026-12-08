# jury

personal nix configuration (NixOS + home-manager). public repo

## work hosts live elsewhere

the work hosts (chaos, east) are defined in a separate private flake, d_jury,
which takes this one as an input. anything that shouldn't reach personal
machines (private work inputs) goes there, so this flake's inputs stay
fetchable everywhere. for d_jury's use, this flake exports:

- `nixosModules.*` — system modules (`nixosModules.zsh`, ...), the `common` and
  `dmodel-common` baselines, `design` (the design-language options), and
  `base` (overlays + nixpkgs config)
- `lib.userModules.*` — per-user home modules: functions from a username to a
  NixOS module, e.g. `lib.userModules.zsh "autumn"`
- `lib.mkNixos { modules; specialArgs ? {}; }` — builds a host with `base` and
  this flake's inputs as the `inputs` specialArg (which its modules expect)

after changing anything here that the work hosts use, push, then
`nix flake update jury` in d_jury.

## private submodules

one flake input comes from a private repo, pulled in as a git submodule so the
config repo itself can stay public:

- `assets/pragmatapro` — proprietary PragmataPro font files (license-restricted,
  kept in a private repo so it's distributed only to me)

it's declared as a relative-path flake input (`url = ./assets/pragmatapro`)
plus `self.submodules = true` in `flake.nix`. relative `git+file://` inputs are
deprecated (resolve against PWD, not the flake root —
<https://github.com/NixOS/nix/issues/12281>), which is why it's a plain path
input now.

### how auth works (and why there's no nix-side credential setup)

the submodule pin is the gitlink commit recorded in this superproject — not the
flake.lock. nix's libgit2 submodule handling reads the submodule tree from the
**local** git object store; it only does a network fetch (over libgit2's libssh2
transport, which can't use your ssh config / agent reliably and will fail auth
on private repos) when the objects for the recorded gitlink rev are **not
present locally**.

so as long as the submodules are checked out via the `git` CLI — which uses
your normal ssh auth (e.g. yubikey + ssh-agent) — nix never needs credentials.
no `nix.conf`, no token, no netrc.

`submodule.recurse=true` is set locally in this repo (`git config --local`) so
`git pull` / `git checkout` keep the submodule working trees in sync with the
gitlink automatically — this is what keeps the local objects present so nix
never hits the failing fetch path. it is **not** set globally; a fresh clone of
this repo needs the bootstrap step below to apply it.

## bootstrapping a new machine

1. authenticate ssh to github (yubikey + ssh-agent, or whatever key is
   authorized for the private repos)

2. recursive clone:

   ```sh
   git clone --recursive git@github.com:adrusi/jury
   cd jury
   git config --local submodule.recurse true
   ```

   (if you cloned non-recursively: `git submodule update --init --recursive`)

3. rebuild:

   ```sh
   nixos-rebuild switch --flake .#kerapace
   ```

## updating the private submodules

`nix flake update` does **not** bump these — the pin is the gitlink, not the
lockfile. update via the `git` CLI (uses ssh, so yubikey/agent applies):

```sh
git submodule update --remote assets/pragmatapro
git add assets/pragmatapro
git commit
```

the next rebuild picks it up automatically (nix reads the new local objects).

**failure mode:** if nix errors with an ssh/auth failure while fetching a
submodule, it means the gitlink rev isn't present in the local submodule object
store (e.g. you pulled a superproject change that bumped the gitlink without
updating the submodule). fix with `git submodule update --init --recursive`.
with `submodule.recurse=true` set (step 2) this shouldn't happen via normal
`git pull`.
