{
  config,
  inputs,
  sources,
  ...
}:
let
  inherit (config.vars) domain;
  installAddon = slug: {
    installation_mode = "force_installed";
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
  };
  normalAddon = slug: {
    installation_mode = "normal_installed";
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
  };
  pref = value: {
    Value = value;
    Status = "default";
  };
  userscript = name: url: {
    src.webpage = url;
    src.regex = "@version\\s+(\\S+)";
    fetch.url = url;
    url.name = "${name}.user.js";
  };
  # violentmonkey userscripts: name -> download url. each gets an nvfetcher
  # source (versioned by its @version header) and is imported declaratively
  userscripts = {
    play-with-mpv = "https://update.greasyfork.org/scripts/416271/Play%20with%20MPV.user.js";
    rss-show-site = "https://update.greasyfork.org/scripts/373252/RSS%2B%20%3A%20Show%20Site%20All%20RSS.user.js";
    image-max-url = "https://raw.githubusercontent.com/qsniyg/maxurl/master/userscript_smaller.user.js";
    wide-github = "https://raw.githubusercontent.com/xthexder/wide-github/master/build/wide-github.user.js";
    allow-copy = "https://update.greasyfork.org/scripts/427575/Selection%20and%20Copying%20Restorer%20%28Universal%29.user.js";
  };
in
{
  flake-file.inputs.zen-browser = {
    url = "github:0xc000022070/zen-browser-flake";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };

  flake-file.inputs.firefox-extensions-declarative = {
    url = "github:firefox-extensions-declarative/firefox-extensions-declarative";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  nvfetcher = builtins.mapAttrs userscript userscripts;

  den.aspects.gui.zen = {
    brew.casks = [ "zen" ];

    homeDarwin.programs.aerospace.settings.on-window-detected = [
      {
        "if" = {
          app-id = "app.zen-browser.zen";
          window-title-regex-substring = "Picture-in-Picture";
        };
        run = [
          "layout tiling"
          "move-node-to-workspace 1"
        ];
      }
      {
        "if".app-id = "app.zen-browser.zen";
        run = "move-node-to-workspace 1";
      }
    ];

    homeLinux =
      { pkgs, ... }:
      let
        # locally built, unsigned xpi; needs xpinstall.signatures.required = false
        declarativeAddon = pkg: {
          installation_mode = "force_installed";
          install_url = "file://${pkg}/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/${pkg.extensionId}.xpi";
          updates_disabled = true;
        };
        # upstream imports IS_FIREFOX from safe-globals, which doesn't export
        # it, so the declarative script import is always skipped; alias the
        # exported IS_FIREFOX_MV2 instead
        declarativeExtensions =
          inputs.firefox-extensions-declarative.packages.${pkgs.stdenv.hostPlatform.system};
        violentmonkey = declarativeExtensions.violentmonkey-declarative.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace src/background/utils/db.js \
              --replace-fail "import { IS_FIREFOX } from '@/common/safe-globals';" \
                "import { IS_FIREFOX_MV2 as IS_FIREFOX } from '@/common/safe-globals';"
          '';
        });
      in
      {
        imports = [ inputs.zen-browser.homeModules.beta ];

        programs.zen-browser = {
          enable = true;
          setAsDefaultBrowser = true;
          nativeMessagingHosts = [ pkgs.keepassxc ];

          profiles.default = {
            presets.betterfox.enable = true;

            # hide the unsigned warning for the locally built extensions only,
            # darken blank pages, use thin scrollbars and wrap plain-text pages
            userContent = ''
              @-moz-document url-prefix("about:addons") {
                /* patched violentmonkey, dearrow-declarative, surfingkeys-declarative */
                addon-card[addon-id="{aecec67f-0d10-4fa7-b7c7-609a2db280cf}"] .addon-card-message,
                addon-card[addon-id="deArrow@ajay.app"] .addon-card-message,
                addon-card[addon-id="surfingkeys@brookhong.github.io"] .addon-card-message {
                  display: none !important;
                }
              }

              /* no white flash on blank tabs/new windows */
              @-moz-document url("about:blank"), url("about:newtab"), url("about:home") {
                html, body { background: #1e1e2e !important; }
              }

              /* thin, subtle scrollbars on every site */
              :root { scrollbar-width: thin !important; }

              /* readable width for raw .txt / .log / .md pages */
              @-moz-document regexp("^(?!.*\\.(html?|php)).*\\.(txt|log|md)$") {
                pre { white-space: pre-wrap !important; max-width: 100ch; margin: auto; }
              }
            '';

            settings = {
              "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
              "zen.welcome-screen.seen" = true;
              "zen.view.window.scheme" = 2;
              "layout.css.prefers-color-scheme.content-override" = 2;
              "browser.shell.checkDefaultBrowser" = false;
              "zen.workspaces.continue-where-left-off" = true;
              "zen.view.compact.hide-tabbar" = true;
              "zen.urlbar.behavior" = "float";
              "media.videocontrols.picture-in-picture.enable-when-switching-tabs.enabled" = true;
              "xpinstall.signatures.required" = false;
              "browser.tabs.unloadOnLowMemory" = true;

              # firefox sync: keep nix as the source of truth
              "services.sync.engine.prefs" = false;
              "services.sync.engine.addons" = false;
              "services.sync.engine.passwords" = false;
              "services.sync.engine.addresses" = false;
              "services.sync.engine.creditcards" = false;
              "services.sync.engine.spaces" = false;
            };

            spacesForce = true;
            spaces = {
              "personal" = {
                position = 1000;
                icon = "👽";
              };
              "financial" = {
                position = 2000;
                icon = "💰";
              };
              "work" = {
                position = 3000;
                icon = "💼";
              };
            };

            # essentials show in every space (all spaces use the default container)
            pins = {
              "home assistant" = {
                url = "https://hass.${domain}";
                isEssential = true;
                position = 101;
              };
              "syncthing" = {
                url = "https://127.0.0.1:8384";
                isEssential = true;
                position = 102;
              };
              "tailscale" = {
                url = "https://console.tailscale.com";
                isEssential = true;
                position = 103;
              };
              "home" = {
                url = "https://${domain}";
                isEssential = true;
                position = 104;
              };
              "links" = {
                url = "https://ld.${domain}";
                isEssential = true;
                position = 105;
              };
              "rss" = {
                url = "https://rss.${domain}";
                isEssential = true;
                position = 106;
              };
              "read" = {
                url = "https://read.${domain}";
                isEssential = true;
                position = 107;
              };
              "drive" = {
                url = "https://drive.google.com";
                isEssential = true;
                position = 108;
              };
              "git" = {
                url = "https://git.${domain}";
                isEssential = true;
                position = 109;
              };
              "kvm" = {
                url = "https://kvm.${domain}";
                isEssential = true;
                position = 110;
              };
              "flowvps" = {
                url = "https://control.flowvps.com/dashboard";
                isEssential = true;
                position = 111;
              };
            };

            mods = [
              "e122b5d9-d385-4bf8-9971-e137809097d0" # No Top Sites
              "253a3a74-0cc4-47b7-8b82-996a64f030d5" # Floating History
              "a6335949-4465-4b71-926c-4a52d34bc9c0" # Better Find Bar
              "f7c71d9a-bce2-420f-ae44-a64bd92975ab" # Better Unloaded Tabs
              "1e86cf37-a127-4f24-b919-d265b5ce29a0" # Lean
              "599a1599-e6ab-4749-ab22-de533860de2c" # Pimp your PiP
              "1b88a6d1-d931-45e8-b6c3-bfdca2c7e9d6" # Remove Tab X
              "e51b85e6-cef5-45d4-9fff-6986637974e1" # Smaller zen toast popup
              "8039de3b-72e1-41ea-83b3-5077cf0f98d1" # Trackpad Animation
              "642854b5-88b4-4c40-b256-e035532109df" # Transparent Zen
              "4c2bec61-7f6c-4e5c-bdc6-c9ad1aba1827" # Vertical Split Tab Groups
              "c8d9e6e6-e702-4e15-8972-3596e57cf398" # Zen Back Forward
            ];

            search = {
              force = true;
              default = "ddg";

              order = [
                "ddg"
                "nix-packages"
                "nixos-options"
                "home-manager-options"
                "mynixos"
                "noogle"
                "nixos-wiki"
                "arch-wiki"
                "forgejo"
                "github"
                "sourcehut"
                "docker-hub"
                "youtube"
                "amazon"
                "reddit"
                "facebook-ads-library"
              ];

              engines = {
                nix-packages = {
                  name = "NixOS Packages";
                  urls = [ { template = "https://search.nixos.org/packages?query={searchTerms}"; } ];
                  definedAliases = [ "@np" ];
                };

                nixos-options = {
                  name = "NixOS Options";
                  urls = [ { template = "https://search.nixos.org/options?query={searchTerms}"; } ];
                  definedAliases = [ "@no" ];
                };

                home-manager-options = {
                  name = "Home Manager Options";
                  urls = [ { template = "https://home-manager-options.extranix.com/?query={searchTerms}"; } ];
                  definedAliases = [ "@hm" ];
                };

                mynixos = {
                  name = "MyNixOS";
                  urls = [ { template = "https://mynixos.com/search?q={searchTerms}"; } ];
                  definedAliases = [ "@nx" ];
                };

                noogle = {
                  name = "Noogle";
                  urls = [ { template = "https://noogle.dev/q?term={searchTerms}"; } ];
                  definedAliases = [ "@ng" ];
                };

                nixos-wiki = {
                  name = "NixOS Wiki";
                  urls = [
                    { template = "https://wiki.nixos.org/w/index.php?title=Special:Search&search={searchTerms}"; }
                  ];
                  definedAliases = [ "@nw" ];
                };

                arch-wiki = {
                  name = "Arch Wiki";
                  urls = [
                    { template = "https://wiki.archlinux.org/index.php?title=Special:Search&search={searchTerms}"; }
                  ];
                  definedAliases = [
                    "@aw"
                    "@arch"
                  ];
                };

                forgejo = {
                  name = "Forgejo";
                  urls = [ { template = "https://git.notalex.org/explore/repos?q={searchTerms}"; } ];
                  definedAliases = [ "@fj" ];
                };

                github = {
                  name = "GitHub";
                  urls = [ { template = "https://github.com/search?q={searchTerms}"; } ];
                  definedAliases = [ "@gh" ];
                };

                sourcehut = {
                  name = "SourceHut";
                  urls = [ { template = "https://sr.ht/projects?search={searchTerms}"; } ];
                  definedAliases = [ "@hut" ];
                };

                docker-hub = {
                  name = "Docker Hub";
                  urls = [ { template = "https://hub.docker.com/search?q={searchTerms}"; } ];
                  definedAliases = [ "@dh" ];
                };

                youtube = {
                  name = "YouTube";
                  urls = [ { template = "https://www.youtube.com/results?search_query={searchTerms}"; } ];
                  definedAliases = [
                    "@yt"
                    "@youtube"
                  ];
                };

                amazon = {
                  name = "Amazon AU";
                  urls = [ { template = "https://www.amazon.com.au/s?k={searchTerms}"; } ];
                  definedAliases = [
                    "@am"
                    "@amazon"
                  ];
                };

                reddit = {
                  name = "Reddit";
                  urls = [ { template = "https://www.reddit.com/search/?q={searchTerms}"; } ];
                  definedAliases = [
                    "@rd"
                    "@reddit"
                  ];
                };

                facebook-ads-library = {
                  name = "Facebook Ads Library";
                  urls = [
                    {
                      template = "https://www.facebook.com/ads/library/?active_status=all&ad_type=all&country=ALL&q={searchTerms}&search_type=keyword_unordered";
                    }
                  ];
                  definedAliases = [ "@fb" ];
                };
              };
            };
          };

          policies = {
            DisableAppUpdate = true;
            DisableTelemetry = true;
            DisableFeedbackCommands = true;
            DisableFirefoxStudies = true;

            DontCheckDefaultBrowser = true;
            NoDefaultBookmarks = true;
            DisablePocket = true;

            OfferToSaveLogins = false;
            PasswordManagerEnabled = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;

            EnableTrackingProtection = {
              Value = true;
              Locked = true;
              Cryptomining = true;
              Fingerprinting = true;
            };

            Preferences = {
              "browser.aboutConfig.showWarning" = pref false;
              "browser.tabs.warnOnClose" = pref false;
              "media.hardware-video-decoding.force-enabled" = pref true;
              "widget.use-xdg-desktop-portal.file-picker" = pref 1;
            };

            ExtensionSettings = {
              "uBlock0@raymondhill.net" = installAddon "ublock-origin";
              "keepassxc-browser@keepassxc.org" = installAddon "keepassxc-browser";
              "surfingkeys@brookhong.github.io" = declarativeAddon declarativeExtensions.surfingkeys-declarative;
              "{aecec67f-0d10-4fa7-b7c7-609a2db280cf}" = declarativeAddon violentmonkey;
              "{c2c003ee-bd69-42a2-b0e9-6f34222cb046}" = normalAddon "auto-tab-discard";
              "{92e6fe1c-6e1d-44e1-8bc6-d309e59406af}" = normalAddon "hover-zoom-plus";
              "{61a05c39-ad45-4086-946f-32adb0a40a9d}" = normalAddon "linkding-extension";
              "{19561335-5a63-4b4e-8182-1eced17f9b47}" = normalAddon "linkding-injector";
              "{7a7b1d36-d7a4-481b-92c6-9f5427cb9eb1}" = normalAddon "wallabagger";
              "{9063c2e9-e07c-4c2c-9646-cfe7ca8d0498}" = normalAddon "old-reddit-redirect";
              "jid1-xUfzOsOFlzSOXg@jetpack" = normalAddon "reddit-enhancement-suite";
              "{762f9885-5a13-4abd-9c77-433dcd38b8fd}" = normalAddon "return-youtube-dislikes";
              "myallychou@gmail.com" = normalAddon "youtube-recommended-videos";
              "deArrow@ajay.app" = declarativeAddon declarativeExtensions.dearrow-declarative;
              "{5cce4ab5-3d47-41b9-af5e-8203eea05245}" = normalAddon "control-panel-for-twitter";
              "{a4c4eda4-fb84-4a84-b4a1-f7c1cbf2a1ad}" = normalAddon "refined-github-";
              "{eac6e624-97fa-4f28-9d24-c06c9b8aa713}" = normalAddon "material-icons-for-github";
              "{74145f27-f039-47ce-a470-a662b129930a}" = normalAddon "clearurls";
              "dont-track-me-google@robwu.nl" = normalAddon "dont-track-me-google1";
              "firefox-extension@steamdb.info" = normalAddon "steam-database";
              "{c84d89d9-a826-4015-957b-affebd9eb603}" = normalAddon "mal-sync";
              "{6057b803-7484-4ce1-88fc-9e837c429b94}" = normalAddon "anilist-extras";
            };

            "3rdparty".Extensions."uBlock0@raymondhill.net".toOverwrite = {
              filterLists = [
                "user-filters"

                # uBlock Origin defaults
                "ublock-filters"
                "ublock-badware"
                "ublock-privacy"
                "ublock-unbreak"
                "ublock-quick-fixes"
                "easylist"
                "easyprivacy"
                "urlhaus-1"
                "plowe-0"

                # Betterfox Enhanced, built-in lists
                "adguard-spyware-url"
                "fanboy-cookiemonster"
                "fanboy-social"
                "ublock-annoyances"

                # more annoyances - cookie notices, newsletter/notification prompts,
                # chat widgets, ai widgets, popup overlays, mobile app banners
                "ublock-cookies-easylist"
                "easylist-newsletters"
                "easylist-notifications"
                "easylist-chat"
                "fanboy-ai-suggestions"
                "adguard-popup-overlays"
                "adguard-mobile-app-banners"

                # Betterfox Enhanced, custom lists
                "https://raw.githubusercontent.com/yokoffing/filterlists/main/click2load.txt"
                "https://raw.githubusercontent.com/DandelionSprout/adfilt/master/LegitimateURLShortener.txt"
              ];

              trustedSiteDirectives = [
                "chrome-extension-scheme"
                "moz-extension-scheme"
              ];
            };

            # keepassxc-browser enforces the below settings
            "3rdparty".Extensions."keepassxc-browser@keepassxc.org".settings = {
              passkeys = true;
              autoCompleteUsernames = true;
              autoRetrieveCredentials = true;
              colorTheme = "system";
              checkUpdateKeePassXC = 0;
              showGettingStartedGuideAlert = false;
              # show an icon in password fields for generating a new password
              usePasswordGeneratorIcons = true;
            };

            # unload inactive tabs on a timer
            "3rdparty".Extensions."{c2c003ee-bd69-42a2-b0e9-6f34222cb046}" = {
              mode = "time-based";
              period = 1800; # seconds (30 minutes)
              number = 0; # don't keep a minimum number of inactive tabs loaded
              pinned = true;
              audio = true;
              form = true;
              prepends = "";
              faqs = false;
            };

            "3rdparty".Extensions."deArrow@ajay.app" = {
              # keep the original thumbnail when nobody has submitted one,
              # instead of a screenshot from a random timestamp
              thumbnailFallback = 2;
              # always offer the button that flips back to the original title/thumbnail
              alwaysShowShowOriginalButton = true;
              showDonationLink = false;
              showUpsells = false;
            };

            # surfingkeys only runs snippets in advanced mode
            "3rdparty".Extensions."surfingkeys@brookhong.github.io" = {
              showAdvanced = true;
              snippets = ''
                // vimium-style keys. surfingkeys defaults (1.17.12): S/D back/forward,
                // E/R tab left/right, e half page up (u already mapped to e),
                // go/t omnibar current/new tab, gf hints in background tab.
                api.map('H', 'S');
                api.map('L', 'D');
                api.map('J', 'E'); // vimium J: previous (left) tab
                api.map('K', 'R'); // vimium K: next (right) tab
                api.map('o', 'go');
                api.map('O', 't');
                api.map('F', 'gf');
                // vimium gt/gT: next/previous tab (surfingkeys: last/first activated tab)
                api.map('gt', 'R');
                api.map('gT', 'E');
                // vimium p/P: open clipboard url in current/new tab (surfingkeys p: passthrough)
                api.mapkey('p', '#4Open the clipboard URL in the current tab', () => {
                    api.Clipboard.read(response => {
                        const url = (response.data || "").trim();
                        if (url) {
                            window.location.assign(url);
                        }
                    });
                });
                api.map('P', 'cc');
                // gi (focus the first edit box), b, f, j/k, gg/G, x/X, yy, T and / already match vimium
              '';
            };

            # violentmonkey
            "3rdparty".Extensions."{aecec67f-0d10-4fa7-b7c7-609a2db280cf}" = {
              options.autoUpdate = 0;
              scripts = map (name: builtins.readFile (sources pkgs).${name}.src) (builtins.attrNames userscripts);
            };
          };
        };
      };
  };
}
