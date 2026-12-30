// What goes next to the game in a desktop download, and the checks on a packed folder (the Desktop builds workflow, docs/tools/desktop-builds.md).
//
//   node tools/desktop-package.mjs text   --platform windows|linux|macos --out <dir> [--build-info <build_info.json>]
//        writes README.txt and NOTICES.txt into <dir>: the flashing notice and the AI line word for word from the site's active notice file (tools/site.json interim.notice), how to run
//        the package, and the engine's licence text (tools/site-licences.json, the same text the web build's About page carries). A draft notice is refused, as build-site.mjs refuses it. The PRIVACY section
//        holds Legal's privacy line and the log-files paragraph (RL-342); --private --net adds the network paragraph, for a build of Orb's that packs net.
//   node tools/desktop-package.mjs lock   --root <exported tree>
//        sets lock_reduce_flashing true in <root>/ui/data/features.json, the same one-word edit the site's export makes (tools/site-pin.mjs, Legal RL-156): the interim's terms hold for a
//        download too. It edits a checkout in place, so it runs only on a CI checkout (GITHUB_ACTIONS=true) or on a root that is not this repository.
//   node tools/desktop-package.mjs text --platform <p> --out <dir> --testers [--channel-file <file>]
//        the outside-testers words (tools/site-tester.json, Legal RL-264), and Legal's permission page as WHAT-YOU-MAY-DO.txt (RL-265). Refused while that file is a draft, and refused while the report-channel line is missing or a placeholder: the real line is Orb's, one line
//        in the git-ignored .private/testers/report-channel.txt, never in git. `verify --testers` reads the package against the same words.
//   node tools/desktop-package.mjs testers --root <exported tree>
//        (path to Alpha 1 job 14) sets testers_package true in <root>/ui/data/features.json: the menu then hides the modes whose testers flag is false in ui/data/modes.json (the campaign, the network row). The
//        outside-testers package only; Orb's own build shows every row. `routes` and `verify` take --testers or --no-testers and check the tree and the packed data agree with the audience.
//   node tools/desktop-package.mjs astc   --root <exported tree>
//        sets textures/vram_compression/import_etc2_astc=true in <root>/project.godot, which Godot requires for a universal macOS export (the Apple silicon half); same guard as `lock`.
//   node tools/desktop-package.mjs verify --platform windows|linux|macos --dir <unpacked package> [--commit <sha>] [--locked | --unlocked]
//        reads the unpacked folder the way a player's machine would find it: the files that must be there and no others (manifestOf: an added override.cfg, script or pack is refused, Legal RL-320), the executable's magic bytes, the pck (appended to the executable, or inside the
//        app), build_info.json with a real commit, README.txt carrying the notice and the AI line, NOTICES.txt carrying the engine's licence, and whether the Reduce flashing lock is
//        compiled in. It cannot RUN a Windows or macOS build on a Linux runner, and says so in its last line.
// Exit 0 when all hold, 1 when one does not, 2 on a usage error.
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { scanRoutes } from './site-routes.mjs';
import { packFiles } from './site-name-scan.mjs';
import { textsProblems } from './webrtc.mjs';
import { inProgram, inTree, loadSnippets, noticeProblems, noticeSection } from './third-party.mjs';

const HERE = import.meta.dirname;
const REPO = resolve(HERE, '..');
// Legal's RL-552 (2026-12-26, docs/legal/flash-reading-rulings.md section 11): the short warning Orb's own copy carries, in place of the site's flashing paragraphs. Word for word.
export const SEIZURE_WARNING = "Seizure warning: flashing, fast pictures; don't play or watch if you or your family have had seizures or photosensitive epilepsy; keep Reduce flashing on and stop if you feel unwell.";
export const PRIVATE_LINE = "ORB-PRIVATE: a private build for Orb and Orb 2 only. Please do not pass it on to anyone else.";   // Legal RL-262 section 1, point 4: the README line of an owner-private package
export const PLATFORMS = ['windows', 'linux', 'macos'];
export const NAMES = { windows: 'orb-combat-ex.exe', linux: 'orb-combat-ex.x86_64', macos: 'Orb Combat EX.app' };
export const LOCK_ON = /"lock_reduce_flashing"\s*:\s*true/;
export const LOCK_OFF = /"lock_reduce_flashing"\s*:\s*false/;

/** The notice file the site uses (tools/site.json interim.notice, default site-interim.json), parsed; a draft is an error. */
export function activeNotice(toolsDir = HERE, noticeFile = null) {   // noticeFile: a notice named by the caller (the self-test names the owner notice, so it does not depend on whether the site is offline: 2026-11-07, the take-down set interim to null and the self-test read the draft default)
  if (!noticeFile && toolsDir === HERE && process.env.ORB_PACKAGE_NOTICE) noticeFile = process.env.ORB_PACKAGE_NOTICE;   // a test hook: the self-test and its child processes name the owner notice; a real package build never sets it
  let notice = noticeFile || 'site-interim.json';
  if (!noticeFile) { try { const c = JSON.parse(readFileSync(join(toolsDir, 'site.json'), 'utf8')); if (c.interim && c.interim.notice) notice = c.interim.notice; } catch { /* the default */ } }
  const f = join(toolsDir, notice);
  const t = JSON.parse(readFileSync(f, 'utf8'));
  if (t.draft !== false) throw new Error(`${f} is still a draft: Legal's words are not in, so no download is packed with them`);
  if (!t.gate || !t.gate.heading || !Array.isArray(t.gate.blocks) || !t.gate.blocks.length || !t.gate.ai) throw new Error(`${f} has no flashing notice or no AI line in its "gate"`);
  return t;
}

// The outside-testers package has its own words (tools/site-tester.json, Legal RL-264) and one line only Orb has: where a tester sends a report. Git holds the placeholder and never the real line; the real one
// is read when the package is made from a git-ignored file, and a package is refused while the line is still the placeholder, is missing, or holds a link, an address, a handle or more than one line.
export const TESTER_NOTICE = 'site-tester.json';
export const REPORT_SLOT = '[REPORT CHANNEL, given with your key]';
export const CHANNEL_FILE = '.private/testers/report-channel.txt';
export const PERMISSION_FILE = 'WHAT-YOU-MAY-DO.txt';   // Legal's permission page (RL-265), beside README.txt: the game's licence line points a player to it by its title

/** The permission file's text, from the testers\' notice. Pure. */
export function permissionText(t) { return t.permission.join('\n') + '\n'; }

/** Why a report-channel line cannot go in a package, or null. Pure. */
export function channelProblem(line) {
  if (typeof line !== 'string' || !line.trim()) return 'there is no report-channel line';
  const t = line.trim();
  if (/[\r\n]/.test(t)) return 'the report-channel line is more than one line';
  if (/\[|\]|REPORT CHANNEL/i.test(t)) return 'the report-channel line is still a placeholder';
  if (/:\/\/|www\.|discord(app)?\.(gg|com)|\b[a-z0-9-]+\.(com|net|org|io|gg|me|app|dev|uk)\b/i.test(t)) return 'the report-channel line holds a link or a web address (a package file is passed around: describe the channel in plain words)';
  if (/@|#\d{3,}/.test(t)) return 'the report-channel line holds an email address or a handle';
  if (t.length < 8 || t.length > 160) return 'the report-channel line is not 8 to 160 characters';
  return null;
}

/** The channel file's text with blank lines dropped (a second line is then refused by channelProblem), or null when there is no file or it is empty. */
export function readChannel(file = join(REPO, CHANNEL_FILE)) {
  if (!existsSync(file)) return null;
  return readFileSync(file, 'utf8').replace(/^\uFEFF/, '').split('\n').map((l) => l.trim()).filter(Boolean).join('\n') || null;
}

/** Problems with the testers' notice's own shape. Pure. */
export function testerShapeProblems(t) {
  const out = [];
  const keys = Array.isArray(t && t.tester) ? t.tester.map((x) => x && x.key).join(',') : '';
  if (keys !== 'who,may,leaves') out.push('the testers\' notice does not hold its three sections (who, may, leaves) in that order');
  else if (t.tester.some((x) => !x.h || !x.p)) out.push('a section of the testers\' notice has no heading or no words');
  if (!t || !Array.isArray(t.permission) || !t.permission.some((l) => l) || t.permission.some((l) => typeof l !== 'string')) out.push('the testers\' notice has no permission page');
  if (!t || !t.credits || !t.notices_header) out.push('the testers\' notice has no credits or no NOTICES header paragraph');
  return out;
}

/** The testers' notice with the report channel filled in. Refuses a notice with the wrong shape, and a line that is missing, a placeholder or not allowed. Pure. */
export function fillChannel(t, channel) {
  const shape = testerShapeProblems(t);
  if (shape.length) throw new Error(shape.join('; '));
  const leaves = t.tester[2];
  if (leaves.p.split(REPORT_SLOT).length !== 2) throw new Error(`the "${leaves.h}" section of the testers' notice does not hold the placeholder "${REPORT_SLOT}" exactly once (git never holds a real channel)`);
  const bad = channelProblem(channel);
  if (bad) throw new Error(`the testers' package is refused: ${bad}. Orb writes one line (a plain description of the private report channel) in ${CHANNEL_FILE}, which git ignores.`);
  return { ...t, tester: [t.tester[0], t.tester[1], { ...leaves, p: leaves.p.replace(REPORT_SLOT, () => channel.trim()) }] };
}

// Legal's RL-204 (docs/legal/page-fixed-lines.md, addendum 2026-10-28): exact public words. A change to any of them is a new ruling; the self-test holds each against that file.
export const WINDOWS_WARN = 'Windows or your antivirus may warn you because the file is not signed with a publisher certificate. If you do not trust the file, do not run it. The commit it was built from is named at the top of this file.';
export const XATTR_LEAD = 'Or, from Terminal, remove the download flag from this app only:';
export const PRIVACY = 'This game has no accounts and does not collect or send any personal data. It saves your settings on your computer. Your operating system or antivirus may check the file on its own.';
// Legal's RL-342 (docs/legal/page-fixed-lines.md, addendum 2026-12-02), word for word: every desktop build adds the first as the PRIVACY section's second paragraph; a build that packs the network (Orb's and
// Orb 2's only; never a testers' package, RL-339) adds the second as its third, and never shows the first two without it.
export const LOG_FILES = 'The game also keeps log files on your computer. When you save a report or a match, or after a run that did not close properly, it puts saved matches and copies of its logs in a report folder there. A saved match holds how the match was set up, what each player pressed, and how long the game took over recent frames, including any slow ones. It also holds your window\'s size, your screen\'s refresh rate, how much memory was free and the game settings you changed. The log copies record what the game did and when, and the name of your graphics card. For a match between two computers, they may also note how well the connection ran and whether each player used the keyboard or a controller. None of these files is sent anywhere unless you send it.';
export const NETWORK = 'This copy can also connect to one other PC on your own home network, only after you choose to host or join a match. The two games send each other the match setup, your button presses and checks that they still agree. No names or files are sent, and nothing goes to the internet. If the two games stop agreeing, a report is saved by itself. If Windows asks, allow private networks only; the note that came with the game says how to remove that permission.';
/** What a pack's file list still holds of the music: the files under the two folders, and the engine's imported copies of a cue's file. `cues`: the cue names of audio/data/music.json. Pure. */
export function musicInPack(paths, cues = ['menu', 'start', 'fight', 'fight_intense', 'end']) {
  const imported = new RegExp('(^|/)\\.godot/imported/(' + cues.join('|') + ')\\.(wav|ogg|mp3)-');
  return paths.map((p) => p.replace(/^res:\/\//, '')).filter((p) => /^audio\/music\/(placeholder|tracks)\//.test(p) || imported.test(p));
}

// The friend's online copy (Legal RL-425, RL-426; docs/legal/privacy-words.md): the blocks that take the places of PW-1, PW-4 and PW-5 in that copy only. Word for word; the self-test holds each against that page.
export const PW4 = 'Nothing leaves your computer unless you send it. The game does not send reports by itself. Orb\'s private report channel is on Discord, a service run by another company, with its own rules and privacy policy. The people in the channel can read your report and see your name there. What you send is also read with the help of AI services run by another company, so its contents leave Orb\'s computer. SAVE REPORT packs the whole report folder into one zip file, including matches you saved earlier. A saved match holds how the match was set up, what each player pressed, and how long the game took over recent frames, including any slow ones. It also holds your window\'s size, your screen\'s refresh rate, how much memory was free and the game settings you changed. The log copies record what the game did and when, and the name of your graphics card. For a match between two computers, they may also note how well the connection ran and whether each player used the keyboard or a controller. The game removes folder paths and your account and computer names from the log copies and from the zip, but it may not catch everything, so look before you send. Please put no personal details in a report: no real name, address, email or account names.';
export const PW5 = 'You download the game through itch.io, a separate service run by another company, with its own rules and privacy policy. It will see your download. If you claim your key with a free itch.io account, Orb will see your account name, so use one with no personal details if you prefer. The game itself collects and sends nothing about you.';
export const PW7 = 'This game has no accounts and sends nothing to a server of ours. It saves your settings on your computer. Your operating system or antivirus may check the file on its own. When you choose to play online, the game connects straight to the other player\'s game. You each learn the other\'s internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours when the game looks it up. The two games send each other the match setup, your fighter\'s look, your button presses and checks that they still agree, encrypted. If they stop agreeing, a report is saved on your computer by itself. Send your code only to the other player, in a private message. If Windows asks, allow private networks only; the note that came with the game says how to remove that permission.';
export const PW7M = 'This game has no accounts and sends nothing to a server of ours. It saves your settings on your computer. Your operating system or antivirus may check the file on its own. When you choose to play online, the game connects straight to the other player\'s game. You each learn the other\'s internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours when the game looks it up. The two games send each other the match setup, your fighter\'s look, your button presses and checks that they still agree, encrypted. If they stop agreeing, a report is saved on your computer by itself. Send your code only to the other player, in a private message. If your Mac asks whether the game may accept incoming connections, choose Allow; you can take that back in System Settings, under Network and then Firewall. If it asks about anything else, tell Orb what it said.';
export const PW7L = "This game has no accounts and sends nothing to a server of ours. It saves your settings on your computer. Your operating system or antivirus may check the file on its own. When you choose to play online, the game connects straight to the other player's game. You each learn the other's internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours when the game looks it up. The two games send each other the match setup, your fighter's look, your button presses and checks that they still agree, encrypted. If they stop agreeing, a report is saved on your computer by itself. Send your code only to the other player, in a private message. Linux does not ask about the firewall, and the game changes nothing in it and opens no port. If online play does not connect, tell Orb.";   // Linux (RL-453): PW-7 with its last sentence replaced
export const PW8 = 'Orb sends you the download privately, through a file-sharing or download service run by another company, with its own rules and privacy policy. That company will see your download, and Orb may see your account name there, so use one with no personal details if you prefer.';
export const PW9 = 'No report leaves your computer unless you send it. The game does not send reports by itself. Orb\'s private report channel is on Discord, a service run by another company, with its own rules and privacy policy. The people in the channel can read your report and see your name there. What you send is also read with the help of AI services run by another company, so its contents leave Orb\'s computer. SAVE REPORT packs the whole report folder into one zip file, including matches you saved earlier. The game removes folder paths and your account and computer names from the log copies and from the zip, but it may not catch everything, so look before you send. Please put no personal details in a report: no real name, address, email or account names.';
export const NO_ASSURANCE = ['safe', 'tested', 'verified', 'virus-free', 'compliant'];

const RUN = {
  windows: [
    'HOW TO RUN (Windows 10 or 11, 64-bit)',
    '  1. Unzip the whole folder (right-click the zip, Extract All). Do not run the game from inside the zip.',
    '  2. Double-click orb-combat-ex.exe.',
    '  The file is not code-signed with a publisher certificate. Windows may show "Windows protected your PC" (SmartScreen):',
    `  choose "More info", then "Run anyway". ${WINDOWS_WARN}`,
  ],
  linux: [
    'HOW TO RUN (Linux, x86_64, with a desktop and OpenGL 3.3 or newer)',
    '  1. Unpack it:  tar -xzf orb-combat-ex-linux-x86_64.tar.gz',
    '  2. Run it:     cd orb-combat-ex-linux-x86_64 && ./orb-combat-ex.x86_64',
    '  The tar keeps the executable bit. If a file manager or a copy dropped it, run:  chmod +x orb-combat-ex.x86_64',
    '  On a Steam Deck, add it to Steam as a non-Steam game, or run it from Desktop Mode.',
  ],
  macos: [
    'HOW TO RUN (macOS 11 or newer, Apple silicon or Intel)',
    '  This app is not signed with an Apple developer certificate and is not notarized, so macOS blocks it the first time. It has an ad-hoc',
    '  signature only, which lets it run on Apple silicon once you allow it. To allow it:',
    '  1. Unzip it and drag "Orb Combat EX.app" to your Applications folder (or anywhere you like).',
    '  2. Try to open it. macOS says it cannot be opened, or that Apple cannot check it for malware. Click Done (not Move to Trash).',
    '  3. Open System Settings > Privacy & Security, scroll to the Security section, find the message about "Orb Combat EX", and click "Open Anyway". Enter your password.',
    '     (On macOS 14 and earlier you can instead Control-click the app, choose Open, then Open.)',
    `  4. ${XATTR_LEAD}  xattr -dr com.apple.quarantine "/Applications/Orb Combat EX.app"`,
    '  You only do this once per download. If you do not trust the file, do not run it: the commit it was built from is named at the top of this file.',
  ],
};
const PLATFORM_LABEL = { windows: 'Windows x86_64', linux: 'Linux x86_64', macos: 'macOS (universal: Apple silicon and Intel)' };

// Legal's RL-428 (docs/legal/webrtc-notices.md): the block the friend's NOTICES.txt holds for the online add-on, followed by the full licence texts, each from the library's own file at the pinned version
// (tools/webrtc-licenses.txt, made when the add-on's zip is here). The friend's copy is not built without them.
export const WEBRTC_NOTICE = "Online play: the WebRTC add-on. The files below are separate components under their own licenses. Nothing in this game's terms limits your rights in them.\n\n- webrtc-native 1.2.2: MIT License. Copyright (c) 2018 Godot Engine. Source: https://github.com/godotengine/webrtc-native/tree/1.2.2-stable\n- godot-cpp: MIT License. Copyright (c) 2017-present Godot Engine contributors. Source: https://github.com/godotengine/godot-cpp/tree/507ed9d840c01a3c5b2a39af8bb4000bfac30bf5\n- libdatachannel 0.24.6: Mozilla Public License 2.0. Copyright Paul-Louis Ageneau and contributors. Source code: https://github.com/paullouisageneau/libdatachannel/tree/6b1e2e620f1e37f0eafeee702eaea0043cb305fd\n- libjuice 1.7.4: Mozilla Public License 2.0. Copyright Paul-Louis Ageneau and contributors. Source code: https://github.com/paullouisageneau/libjuice/tree/b89c792e3612faf2f12cf35bcc56857313a06be3\n- Mbed TLS 3.6.7: Apache License 2.0. Copyright The Mbed TLS Contributors. Source: https://github.com/Mbed-TLS/mbedtls/tree/068ff080b369adfac81509f9b57b2afabaf82dc5\n- libsrtp 2.8.0: BSD 3-Clause. Copyright (c) 2001-2017 Cisco Systems, Inc. Source: https://github.com/cisco/libsrtp/tree/24b3bf8f19b6f5ab4cd2bcceb4f4064efca86fd5\n- usrsctp: BSD 3-Clause. Copyright (c) 2015, Randall Stewart and Michael Tuexen. Source: https://github.com/paullouisageneau/usrsctp/tree/fec583d54493f879d2ae44a743423bf8a04371ab\n- plog: MIT License. Copyright (c) 2022 Sergey Podobry. Source: https://github.com/SergiusTheBest/plog/tree/94899e0b926ac1b0f4750bfbd495167b4a6ae9ef";
export const WEBRTC_TEXTS = 'tools/webrtc-licenses.txt';
export const WEBRTC_MARK = '==== The license texts of the online add-on ====';
// Orb's own build with Play online (Legal RL-509; desktop-local-build --lan --online): the add-on's release library beside the program, and the line the build adds to the in-game licenses page.
export const ADDON_DLL = 'libwebrtc_native.windows.template_release.x86_64.dll';
export const LICENCE_POINTER = "Online play uses the WebRTC add-on. Its license texts are in NOTICES.txt, in the game's folder.";
// the friend's online copy (docs/tools/friend-online-step.md): the add-on's release library of each platform, where it sits in the package folder (on a Mac inside the app)
export const ADDON_SO = 'libwebrtc_native.linux.template_release.x86_64.so';
export const ADDON_FRAMEWORK = 'libwebrtc_native.macos.template_release.universal.framework';
export const ADDON_DYLIB = 'libwebrtc_native.macos.template_release.universal.dylib';
export const ADDON_LIBS = { windows: ADDON_DLL, linux: ADDON_SO, macos: `Orb Combat EX.app/Contents/Frameworks/${ADDON_FRAMEWORK}/${ADDON_DYLIB}` };
/** What a pack's file list says about net/ in a package that may hold it: problems (empty when net/lan_link.gd is packed and nothing under net/tools/ is). Pure. */
export function netPackProblems(paths) {
  const rel = paths.map((p) => p.replace(/^res:\/\//, ''));
  const out = [];
  if (!rel.some((p) => p.startsWith('net/lan_link.gd'))) out.push('net/lan_link.gd is not in the pack: the network code did not go in');
  const tools = rel.filter((p) => p.startsWith('net/tools/'));
  if (tools.length) out.push(`${tools.length} file(s) under net/tools/ are in the pack (${tools[0]})`);
  return out;
}

// Legal's RL-430 (a Mac) and RL-443 (Windows): docs/legal/friend-readme-words.md. The same find lines for both; only the replacements say which computer. Each find occurs once in its part.
// where: who and may are the README sections of that key; permission is WHAT-YOU-MAY-DO.txt (its lines joined).
export const FRIEND_PAIRS = [
  { where: 'who', find: 'or give your key or this folder to anyone.', to: 'or give your download link or this folder to anyone.' },
  { where: 'may', find: 'You may play it on your own computer or Steam Deck and tell Orb what you think.', to: (m) => `You may play it on your own ${m ? 'Mac' : 'computer'}, not one from work or school, and tell Orb what you think.` },
  { where: 'may', find: 'take the game apart, or reuse its art, writing, sound, code or name.', to: 'take the game apart, or reuse its art, writing, sound, code or name. A portfolio or a talk counts as public.' },
  { where: 'may', find: 'the permission page that came with your key says the same in friendlier words.', to: 'the permission page in your folder says the same in friendlier words.' },
  { where: 'permission', find: '- play the build on your own computer or Steam Deck;', to: (m) => `- play the build on your own ${m ? 'Mac' : 'computer'};` },
  { where: 'permission', find: '- give the build, its files or your download key to anyone;', to: '- give the build, its files or your download link to anyone;' },
  { where: 'permission', find: 'Tell Orb through the private report channel that came with your key.', to: 'Tell Orb through your private report channel.' },
];
// the Windows run steps' friend-only lines (RL-443 part A), straight after the WINDOWS_WARN line, indented two spaces
export const FRIEND_WIN_LINES = [
  '  If Windows says "Smart App Control" blocked this app, or there is no "Run anyway" button, stop and tell Orb. Do not turn Smart App Control off.',
  '  Do not turn off any other Windows security setting or your antivirus, and do not add an exception. If your antivirus removes the file or says it found something, stop and tell Orb.',
  '  The first time you host or join an online match, Windows may show a "Windows Security Alert" about the firewall. That is Windows asking: the game changes nothing in your firewall itself.',
  '  Leave only "Private networks" ticked and click "Allow access". Do not tick "Public networks". If Windows asks for an administrator\'s password, click Cancel and tell Orb.',
  '  If you click Cancel on the alert, online play may not connect. If it does not, tell Orb; do not change your network type or any other setting to make it work.',
  '  To take that permission away afterwards: Windows Security, Firewall & network protection, Allow an app through firewall, Change settings, then remove Orb Combat EX from the list. This needs your PC\'s administrator.',
];
// the Linux run steps' friend lines (RL-453, RL-457; docs/legal/friend-readme-words-linux.md): they take the place of the testers' Steam Deck line. No file is shipped for NixOS: the command is in the README.
export const FRIEND_LINUX_STEAM_DECK = "  On a Steam Deck, add it to Steam as a non-Steam game, or run it from Desktop Mode.";
export const FRIEND_LINUX_LINES = [
  "  Check the file before you unpack it: Orb sends its checksum in a separate private message. Run sha256sum on the file and compare. If they differ, do not run it; tell Orb.",
  "  Nothing installs: the game runs from this folder. It asks for no administrator rights, so do not run it with sudo or as root.",
  "  On NixOS, the program cannot find the system libraries by itself. From the folder, run:  nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64",
  "  Or, without flakes, run:  nix-shell -p steam-run-free --run \"steam-run ./orb-combat-ex.x86_64\"",
  "  Like any nix command, these download what they name from the NixOS project's servers, not from Orb, and install nothing. The first line takes nixpkgs from your own flake registry: if that is not the one your system is built from, the libraries may not match your graphics drivers, and the window may stay black. If your NixOS is too old to know steam-run-free, stop and tell Orb: the other way turns on a package with a non-free license, which is your decision and not a step to take on your own.",
  "  If no window appears, or nothing draws, you may add one of these after the program's name, one at a time, and tell Orb which one worked:  --display-driver x11  or  --rendering-driver opengl3",
  "  If the window stays black, or the program prints a line with MESA-LOADER or libGL error, copy that whole line to Orb, with any user name or folder name taken out, and change nothing on your system.",
  "  If NixOS says a graphics driver is missing, tell Orb what it said; the fix is a setting in your own system configuration, and whether to change it is your choice.",
  "  If the game does not start, or says something is missing, stop and tell Orb what it said. Do not turn off any security feature of your system to make it start.",
  "  This copy has no home-network (LAN) mode: use Play online. Linux does not ask about the firewall, and the game changes nothing in it and opens no port. If online play does not connect, tell Orb. Do not open ports or change your firewall or router to make it work.",
];
// a Mac's (RL-430 part B): step 1 is reworded, and one line follows the Terminal step
export const FRIEND_MAC_STEP1 = ['  1. Unzip it and drag "Orb Combat EX.app" to your Applications folder (or anywhere you like).', '  1. Double-click the downloaded file to unpack it, then drag "Orb Combat EX.app" to your Applications folder.'];
export const FRIEND_MAC_ASK = '     Ask Orb before you use this step.';
/** The run steps of a platform, with the friend's lines when `friend` (the notice's .friend). Pure; throws when a line to change is not there exactly once. */
export function runLines(platform, friend = null) {
  const base = RUN[platform];
  if (!friend) return base;
  const at = (pred, what) => { const i = base.reduce((a, l, j) => (pred(l) ? [...a, j] : a), []); if (i.length !== 1) throw new Error(`the run steps do not hold ${what} exactly once, so the friend's run steps cannot be made from them`); return i[0]; };
  if (platform === 'windows') { const i = at((l) => l.includes(WINDOWS_WARN), 'the Windows warning line'); return [...base.slice(0, i + 1), ...FRIEND_WIN_LINES, ...base.slice(i + 1)]; }
  if (platform === 'macos') { const i = at((l) => l === FRIEND_MAC_STEP1[0], 'Mac step 1'), j = at((l) => l.includes(XATTR_LEAD), 'the Terminal step'); return base.flatMap((l, k) => (k === i ? [FRIEND_MAC_STEP1[1]] : k === j ? [l, FRIEND_MAC_ASK] : [l])); }
  if (platform === 'linux') { const i = at((l) => l === FRIEND_LINUX_STEAM_DECK, 'the Steam Deck line'); return [...base.slice(0, i), ...FRIEND_LINUX_LINES, ...base.slice(i + 1)]; }
  return base;
}

/** The friend's words, made from the testers' words (filled or not): PW-8 for PW-5, PW-9 for PW-4, the Mac's report key, and the PRIVACY section PW-7 (PW-7M on a Mac) then PW-2. Pure; throws when a block to be replaced is not there exactly once. */
export function friendNotice(t, platform) {
  const swap = (s, a, b, what) => { if (s.split(a).length !== 2) throw new Error(`the testers' words do not hold ${what} exactly once, so the friend's words cannot be made from them`); return s.replace(a, () => b); };
  const mac = platform === 'macos';
  let who = { ...t.tester[0], p: swap(t.tester[0].p, PW5, PW8, 'block PW-5') };
  let may = t.tester[1].p, permission = t.permission.join('\n');
  for (const x of FRIEND_PAIRS) {
    const to = typeof x.to === 'function' ? x.to(mac) : x.to, what = `"${x.find.slice(0, 40)}"`;
    if (x.where === 'who') who = { ...who, p: swap(who.p, x.find, to, what) };
    else if (x.where === 'may') may = swap(may, x.find, to, what);
    else permission = swap(permission, x.find, to, what);
  }
  let leaves = swap(t.tester[2].p, PW4, PW9, 'block PW-4');
  if (platform === 'macos') leaves = swap(leaves, '(F9 on a keyboard)', '(fn + F9 on a Mac keyboard)', 'the report key');
  return { ...t, permission: permission.split('\n'), tester: [who, { ...t.tester[1], p: may }, { ...t.tester[2], p: leaves }], friend: { platform, privacy: [platform === 'macos' ? PW7M : platform === 'linux' ? PW7L : PW7, LOG_FILES] } };
}

/** The firewall lines of Orb's online build (RL-509 (3)): the alert, private networks only, and how to remove the permission. Legal's RL-443 words. */
export const onlineRunLines = () => [FRIEND_WIN_LINES[2], FRIEND_WIN_LINES[3], FRIEND_WIN_LINES[5]];

/** README.txt for a platform. `info` is build_info.json ({commit, date}). Pure. */
export function readmeText(platform, notice, info, opts = {}) {
  if (!PLATFORMS.includes(platform)) throw new Error(`platform "${platform}" is not one of ${PLATFORMS.join(', ')}`);
  if (opts.net && (!opts.private || notice.tester)) throw new Error("only an owner-private package may say it connects to another PC: a testers' package may not pack the network (RL-339)");
  if (opts.online && (!opts.net || platform !== 'windows')) throw new Error("only Orb's own Windows build that packs the network may carry the online words (RL-509)");
  const g = notice.gate;
  const lines = [
    `${notice.title || 'Orb Combat EX (working title)'}`,
    `Development build for ${PLATFORM_LABEL[platform]}`,
    `Commit ${info.commit}, ${info.date}`,
    ...(opts.private ? [PRIVATE_LINE] : []),
    '',
    ...(opts.private ? [SEIZURE_WARNING] : [g.heading.toUpperCase(), ...g.blocks.map((b) => b.p).filter(Boolean), ...(g.under ? [g.under] : [])]),
    '',
    'HOW THIS GAME WAS MADE',
    g.ai,
    '',
    ...(notice.tester ? notice.tester.slice(0, 2).flatMap((x) => [x.h.toUpperCase(), x.p, '']) : []),
    'PRIVACY',
    ...(notice.friend ? notice.friend.privacy : [opts.online ? PW7 : PRIVACY, LOG_FILES, ...(opts.net ? [NETWORK] : [])]),   // PW-7 in place of PW-1, which would be untrue (RL-509 (4))
    '',
    ...(notice.tester ? notice.tester.slice(2).flatMap((x) => [x.h.toUpperCase(), x.p, '']) : []),
    ...(notice.friend ? [NOTE_LINE, ''] : []),
    ...runLines(platform, notice.friend || null),
    ...(opts.online ? onlineRunLines() : []),
    '',
    ...(notice.tester ? ['CREDITS AND LICENSES', notice.credits] : ['LICENSES', '  NOTICES.txt in this folder holds the license and copyright text of the Godot Engine this game runs on, the font it ships and the engine\'s other components.']),
    '',
  ];
  return lines.join('\n');
}

/** NOTICES.txt from tools/site-licences.json (the structure build-site.mjs's About page reads). Pure. */
export function noticesText(lic, header = null, third = '') {   // third: tools/third-party.mjs noticeSection, for other people's code the game holds (RL-289)
  if (!lic || !lic.license_text || !lic.licenses) throw new Error('tools/site-licences.json has no license_text or licenses (run tools/site_licences.gd)');
  const out = [];
  if (header) out.push(header, '');
  out.push('GODOT ENGINE', `This game runs on the Godot Engine ${lic.godot_version} (godotengine.org), under its MIT License:`, '', lic.license_text, '');
  const fonts = (lic.copyright || []).filter((x) => /open sans/i.test(x.name));
  out.push('OPEN SANS');
  for (const c of fonts) for (const p of c.parts) out.push(`${c.name}: copyright ${(p.copyright || []).join('; ')}. Licensed under the SIL Open Font License, Version 1.1 (OFL-1.1):`);
  if (lic.licenses['OFL-1.1']) out.push('', lic.licenses['OFL-1.1']);
  if (third) out.push('', third);
  out.push('', 'OTHER COMPONENTS IN THE ENGINE', 'The components the Godot Engine itself lists, with their copyright holders and licenses. The license texts follow.', '');
  for (const c of lic.copyright || []) {
    if (/^godot engine$/i.test(c.name)) continue;
    for (const p of c.parts) out.push(`- ${c.name}: ${(p.copyright || []).join('; ')} (${p.license || ''})`);
  }
  for (const name of Object.keys(lic.licenses).sort()) {
    if (name === 'OFL-1.1') continue;
    out.push('', `==== ${name} ====`, lic.licenses[name]);
  }
  out.push('');
  return out.join('\n');
}

/** Whether `lock` and `astc` may edit `root`: an error message, or null. A git checkout (a `.git` in it, a folder or a worktree's file) only on a CI checkout; an export without .git (git archive HEAD, a copy of it, even one run
 *  with its own copy of this script) is a scratch tree anywhere. The test is the tree it is given, not where this script lives. */
export function lockGuard(root, env = process.env) {
  return existsSync(join(resolve(root), '.git')) && env.GITHUB_ACTIONS !== 'true' ? `refusing to edit ${resolve(root)}: it has a .git, so it is a working checkout, and these commands edit the tree they are given (outside CI, pass an export without .git, such as git archive HEAD, as --root)` : null;
}

/** Sets lock_reduce_flashing true in <root>/ui/data/features.json. Returns true when it changed the file, false when it was already true. */
export function lockReduceFlashing(root) {
  const ff = join(root, 'ui', 'data', 'features.json');
  const txt = readFileSync(ff, 'utf8');
  if (!/"lock_reduce_flashing"\s*:/.test(txt)) throw new Error(`${ff} has no lock_reduce_flashing: this commit is older than UI's rf-lock`);
  if (LOCK_ON.test(txt)) return false;
  writeFileSync(ff, txt.replace(/"lock_reduce_flashing"\s*:\s*false/, '"lock_reduce_flashing": true'));
  return true;
}

/**
 * The version number into the exports' own version fields (A-TOOLS-07, 2026-11-14): the Windows preset's file_version and product_version ("<major>.<minor>.<build>.0", the four-number form a Windows exe
 * carries) and the macOS preset's version ("<major>.<minor>.<build>"), from tools/version.json, in <root>/export_presets.cfg. Only those keys, each once. Returns the lines it set (empty when they already held it).
 */
export function setVersionFields(root, version) {
  const f = join(root, 'export_presets.cfg');
  let txt = readFileSync(f, 'utf8');
  const v = `${version.major}.${version.minor}.${version.build}`, w = `${v}.0`;
  const set = [];
  for (const [key, value] of [['application/file_version', w], ['application/product_version', w], ['application/version', v]]) {
    const re = new RegExp(`^${key}=".*"[ \\t]*$`, 'm');
    const n = (txt.match(new RegExp(`^${key}=".*"[ \\t]*$`, 'gm')) || []).length;
    if (n !== 1) throw new Error(`${f}: expected ${key} once, found it ${n} times (the presets moved: tools/desktop-package.mjs setVersionFields is out of date)`);
    const line = `${key}="${value}"`;
    if (!txt.includes(`\n${line}`) && !txt.startsWith(line)) { txt = txt.replace(re, line); set.push(line); }
  }
  if (set.length) writeFileSync(f, txt);
  return set;
}

// ---- the routes check (Legal RL-203 condition 3 and RL-204 condition 1): what a desktop build has no hostname test to rely on -------------------------------------------------------------------
/** The six words that start a run with no flashing notice (ui/hud/ui_hud.gd BYPASS_WORDS), as reviewed. A seventh is a new rule. They are honoured off the web on purpose (a bench, a scripted shot); none writes the lock. */
export const SIX_WORDS = ['bench', 'frames', 'shot', 'nonotice', 'flashcap', 'study'];
// what could lift the lock or the reduced register: a write of the lock flag, of the debug key, of the option to anything, or of the register
const LIFT = /"lock_reduce_flashing"|flash_legacy\s*=(?!=)|set_option\(\s*"reduce_flashing"|settings_set\(\s*"reduce_flashing"|\[\s*"reduce_flashing"\s*\]\s*=(?!=)|\b(reduced_flashing|force_reduced|flash_calm)\s*=(?!=)/;
const ARG_READS = /\b(args\.has\(|args\[|args\.get\(|OS\.get_cmdline|get_cmdline_user_args|notice_args_text|arg_names)/;
// the engine's network classes and res://net; the project's own network classes are every class_name under net/, read from the folder (Legal RL-374 (4)), never a list kept by hand
const NET_TOKENS = /\b(HTTPRequest|HTTPClient|ENet[A-Za-z]*|PacketPeer[A-Za-z]*|UDPServer|TCPServer|StreamPeer(TCP|TLS)|WebSocket[A-Za-z]*|WebRTC[A-Za-z]*|MultiplayerAPI|MultiplayerPeer)\b|res:\/\/net\b/;

/** Every class_name declared in a .gd under <root>/net, its subfolders included ([] when there is no net folder). */
export function netClassNames(root) {
  const out = new Set();
  const walkNet = (d) => {
    let ents = [];
    try { ents = readdirSync(d, { withFileTypes: true }); } catch { return; }
    for (const e of ents) {
      if (e.isDirectory()) walkNet(join(d, e.name));
      else if (e.name.endsWith('.gd')) for (const m of readFileSync(join(d, e.name), 'utf8').matchAll(/^[ \t]*(?:@\w+(?:\([^)\n]*\))?[ \t]+)*class_name[ \t]+([A-Za-z_]\w*)/gm)) out.add(m[1]);
    }
  };
  walkNet(join(root, 'net'));
  return [...out].sort();
}

/** A GDScript line without its comment: a "#" outside a string starts one, and comments are not in a packed script. */
export function codeOfLine(line) {
  let quote = null;
  for (let i = 0; i < line.length; i++) {
    const c = line[i];
    if (quote) { if (c === '\\') i++; else if (c === quote) quote = null; } else if (c === '"' || c === "'") quote = c; else if (c === '#') return line.slice(0, i);
  }
  return line;
}

// Legal's RL-374: one path to Netcode's link may stay in a package that holds no network code: this constant, in this file, loaded only behind lan_play, not web and the exists test.
export const LAN_FILE = 'render/core/main.gd';
export const LAN_CONST = 'const LAN_LINK := "res://net/lan_link.gd"';
const LAN_TERMS = ['UiData.feature("lan_play")', 'not OS.has_feature("web")', 'ResourceLoader.exists(LAN_LINK)'];
// RL-508: a second switch, online_play, may open the same link (Play online with no home network). It is held to everything lan_play is; the one "or" allowed is this bracket, in lan_play's place.
export const NET_SWITCHES = ['lan_play', 'online_play'];
const LAN_EITHER = '(UiData.feature("lan_play") or UiData.feature("online_play"))';
// RL-508: online_play alone opens no home-network socket. The link's lanOn starts true, so the only write of it is this one, from lan_play, and behind the bracket it comes straight after the load.
const LAN_ON_SET = /^\t+[A-Za-z_][A-Za-z0-9_.]*\.lanOn = UiData\.feature\("lan_play"\)$/;
const LAN_ON_FROM = '.lanOn = UiData.feature("lan_play")';
const OR_WORD = /(^|[^A-Za-z0-9_])or($|[^A-Za-z0-9_])|\|\|/;

/** Whether a line opens the block the link may be loaded in: an `if` whose condition is a plain "and" chain holding the three terms (other terms only narrow it). */
function isLanGuard(code) {
  const m = /^\t+if (.+):$/.exec(code);
  if (!m) return false;
  const terms = m[1].split(' and ').map((t) => t.trim()).map((t) => (t === LAN_EITHER ? LAN_TERMS[0] : t));
  if (terms.some((t) => OR_WORD.test(t))) return false;
  return LAN_TERMS.every((t) => terms.includes(t)) && terms.every((t) => t.split('(').length === t.split(')').length);
}

/** RL-374's conditions on the link's path and on lan_play, over the packed scripts. `allowed` is the line of LAN_FILE (from 0) that may name res://net, or -1. Pure but for `read`. */
export function lanProblems(read, scripts) {
  const problems = [];
  let allowed = -1;
  for (const rel of scripts) {
    const text = read(rel);
    if (text === null) continue;
    const lines = text.split(String.fromCharCode(13)).join('').split(String.fromCharCode(10));
    let guard = -1, fn = '', either = false, owed = null;
    lines.forEach((line, i) => {
      const code = codeOfLine(line).trimEnd();
      if (!code.trim()) return;
      const indent = /^\t*/.exec(code)[0].length;
      if (guard >= 0 && indent <= guard) guard = -1;
      if (owed) { if (code !== owed.want) problems.push(owed.problem); owed = null; }
      const f = /^(?:static )?func (\w+)/.exec(code);
      if (f) fn = f[1]; else if (indent === 0) fn = '';
      const at = `${rel}:${i + 1}`, said = code.trim().slice(0, 60);
      // the path's name
      if (/\bLAN_LINK\b/.test(code)) {
        if (rel !== LAN_FILE) problems.push(`${at} uses LAN_LINK (${said}): only ${LAN_FILE} may name the link (RL-374)`);
        else if (code === LAN_CONST && allowed < 0) allowed = i;
        else if (isLanGuard(code)) { guard = indent; either = code.includes(LAN_EITHER); }
        else if (guard < 0 || /\bLAN_LINK\b/.test(code.replace(/(?<![A-Za-z0-9_.])load\(LAN_LINK\)/g, ''))) problems.push(`${at} uses LAN_LINK outside its guarded load (${said}): it is loaded only inside \`if ... ${LAN_TERMS.join(' and ')}:\`, where lan_play's term may be ${LAN_EITHER} (RL-374, RL-508)`);
      }
      // the home network's switch on the link
      if (!rel.startsWith('net/')) {
        if (/\blanOn\b/.test(code) && !(rel === LAN_FILE && LAN_ON_SET.test(code))) problems.push(`${at} names lanOn other than by setting it from feature("lan_play") in ${LAN_FILE} (${said}): online_play alone must open no home-network socket (RL-508)`);
        if (/\blan_link\s*\.\s*(set|set_deferred|set_indexed)\s*\(/.test(code)) problems.push(`${at} sets a member of the link by name (${said}): it could be lanOn (RL-508)`);
        if (guard >= 0 && either && code.includes('load(LAN_LINK)')) {
          const made = /^(\t+)(?:var )?([A-Za-z_][A-Za-z0-9_.]*) *:?= *load\(LAN_LINK\)/.exec(code);
          const problem = `${at} loads the link behind ${LAN_EITHER} and the next line does not set its lanOn from lan_play (${said}): it starts true, so online_play alone would offer the home network (RL-508)`;
          if (made) owed = { want: made[1] + made[2] + LAN_ON_FROM, problem }; else problems.push(problem);
        }
      }
      // lan_play and online_play: read, never set
      for (const sw of NET_SWITCHES) if (code.replace(new RegExp(`\\bfeature\\("${sw}"\\)`, 'g'), '').includes(sw)) problems.push(`${at} names ${sw} other than by reading it with feature() (${said}): no packed script, argument or saved file may turn it on (RL-374, RL-508)`);
      if (/\bset_feature\b/.test(code) && !/^static func set_feature\(/.test(code) && code.replace(/\bset_feature\(\s*"[A-Za-z0-9_]+"\s*,/g, '').match(/\bset_feature\b/)) problems.push(`${at} sets a feature whose name is not written out (${said}): it could be lan_play or online_play (RL-374, RL-508)`);
      if (rel !== 'ui/core/ui_data.gd') {
        if (/\b_feature_override\b|\._features\b/.test(code)) problems.push(`${at} reaches into the feature flags' store (${said}): it could turn lan_play or online_play on (RL-374, RL-508)`);
      } else {
        if (/\b_features\s*(\[[^\]]*\]\s*)?=(?!=)|\b_features\.(merge|assign|set|get_or_add)\(/.test(code) && code.trim() !== '_features = _read(FEATURES_PATH).get("features", {})') problems.push(`${at} fills the feature flags from somewhere else (${said}): they are read from features.json only (RL-374)`);
        if (/\b_feature_override\s*(\[[^\]]*\]\s*)?=(?!=)|\b_feature_override\.(merge|assign|set|get_or_add)\(/.test(code) && fn !== 'set_feature' && !/^static var /.test(code)) problems.push(`${at} overrides a feature outside set_feature() (${said}) (RL-374)`);
        if (/^const FEATURES_PATH\b/.test(code) && code !== 'const FEATURES_PATH := "res://ui/data/features.json"') problems.push(`${at} reads the feature flags from another file (${said}): a saved file could turn lan_play or online_play on (RL-374, RL-508)`);
      }
    });
    if (owed) problems.push(owed.problem);
  }
  return { allowed, problems };
}

// Folders that hold the project's records and never ship (the audit of 2026-11-07 was found inside builds on 2026-12-03: no preset excluded it): every preset excludes them, and a built pack holding one is refused.
export const NEVER_PACKED = ['audit', 'tools', 'ui/demo'];   // tools/ holds the capture path's notice skip (flash_worst.gd) and ui/demo/ a demo that writes notice_auto from an argument: neither is ever in a package (Legal RL-469 (b))

/** The paths in a built program's pack: the pack inside an exported program (the pack, its size in 8 bytes, "GDPC"), or a .pck's own bytes. Throws when the list cannot be read. */
export function packPaths(bytes) {
  let pack = bytes;
  if (bytes.toString('latin1', 0, 4) !== 'GDPC') {
    const n = bytes.length;
    const size = n >= 12 && bytes.toString('latin1', n - 4) === 'GDPC' ? Number(bytes.readBigUInt64LE(n - 12)) : -1;
    if (!(size >= 64) || size > n - 12) throw new Error('no pack where the program says one is');
    pack = bytes.subarray(n - 12 - size, n - 12);
  }
  const paths = packFiles(pack).map((f) => f.path);
  if (!paths.length) throw new Error('the pack lists no file');
  return paths;
}

/** The pack's file-list hash (Legal RL-449 (5), G21): two lines a person can compare between the friend's build record on Orb's PC and a reading on a runner. `list` is the sha256 over every file's path and size, in path order;
 *  `content` also takes each file's own sha256 (stricter: two builds of one commit may differ in a compiled file and still hold the same list). Accepts an exported program or a .pck, as packPaths does. Throws when the pack cannot be read. */
export function packListHash(bytes) {
  let pack = bytes;
  if (bytes.toString('latin1', 0, 4) !== 'GDPC') {
    const n = bytes.length;
    const size = n >= 12 && bytes.toString('latin1', n - 4) === 'GDPC' ? Number(bytes.readBigUInt64LE(n - 12)) : -1;
    if (!(size >= 64) || size > n - 12) throw new Error('no pack where the program says one is');
    pack = bytes.subarray(n - 12 - size, n - 12);
  }
  const files = packFiles(pack).sort((a, b) => (a.path < b.path ? -1 : a.path > b.path ? 1 : 0));
  if (!files.length) throw new Error('the pack lists no file');
  const list = createHash('sha256'), content = createHash('sha256');
  for (const f of files) {
    list.update(`${f.path} ${f.size}\n`);
    content.update(`${f.path} ${f.size} ${createHash('sha256').update(pack.subarray(f.offset, f.offset + f.size)).digest('hex')}\n`);
  }
  return { count: files.length, list: list.digest('hex'), content: content.digest('hex') };
}

/** The presets of an export_presets.cfg text as { name, exclude: [globs] }. */
export function presetsOf(text) {
  const out = [];
  let cur = null;
  for (const line of text.split(String.fromCharCode(10))) {
    const sec = /^\[preset\.(\d+)\]\s*$/.exec(line);
    if (sec) { cur = { name: '', exclude: [] }; out.push(cur); continue; }
    if (/^\[/.test(line)) { cur = null; continue; }
    if (!cur) continue;
    const n = /^name="(.*)"\s*$/.exec(line);
    if (n) cur.name = n[1];
    const x = /^exclude_filter="(.*)"\s*$/.exec(line);
    if (x) cur.exclude = x[1].split(',').map((s) => s.trim()).filter(Boolean);
  }
  return out;
}

const globToRegex = (g) => new RegExp('^' + g.replace(/[.+^${}()|[\]\\]/g, String.fromCharCode(92) + '$&').replace(/\*/g, '.*'));

/** The folders of checks and tools beside the render code, and the two files in them that the game itself loads (main.gd the capture hook, split_rig.gd the drawn place). */
export const RENDER_TOOL_DIRS = ['render/tools', 'render/camera/tests'];
export const RENDER_TOOLS_KEPT = ['render/tools/drawn_place.gd', 'render/tools/flash_capture.gd'];

/** Problems with one desktop preset's exclude list over those folders: a script that would be packed though the game does not load it, or one the game loads that would be left out. */
export function renderToolProblems(root, preset, exclude) {
  const res = exclude.map(globToRegex), out = [];
  for (const dir of RENDER_TOOL_DIRS) {
    if (!existsSync(join(root, dir))) continue;
    for (const rel of walk(join(root, dir), root).filter((f) => /\.(gd|tscn)$/.test(f)).sort()) {
      const left = res.some((re) => re.test(rel)), kept = RENDER_TOOLS_KEPT.includes(rel);
      if (kept && left) out.push(`export_presets.cfg: the "${preset}" preset leaves out ${rel}, which the game loads`);
      if (!kept && !left) out.push(`export_presets.cfg: the "${preset}" preset packs ${rel}: exclude it, or name it in RENDER_TOOLS_KEPT (tools/desktop-package.mjs) if the game loads it`);
    }
  }
  return out;
}

export const PROOF_ARG = '--audio-proof';
const PROOF_BRANCH = /^func _ready\(\) -> void:\n\tif OS\.get_cmdline_user_args\(\)\.has\("--audio-proof"\):\n\t\tadd_child\(load\("res:\/\/audio\/audio_proof\.gd"\)\.new\(\)\)[^\n]*\n\t\treturn\n/m;

/** Problems with the sound proof's argument (empty when it holds, or when no packed script reads it). `read` gives a file's text or null. */
export function audioProofProblems(read, scripts) {
  const entry = 'render/core/boot_entry.gd', proof = 'audio/audio_proof.gd';
  const code = (rel) => (read(rel) || '').split('\r').join('').split('\n').filter((l) => !/^\s*#/.test(l)).join('\n');
  const readers = [...new Set([entry, ...scripts])].filter((rel) => code(rel).includes(PROOF_ARG));
  if (!readers.length) return [];
  const out = [];
  const others = readers.filter((rel) => rel !== entry);
  if (others.length) out.push(`${PROOF_ARG} is read outside the game's entry (${others.join(', ')}): only ${entry} may read it`);
  const text = code(entry);
  if (!PROOF_BRANCH.test(text) || text.split(PROOF_ARG).length !== 2) out.push(`${entry}: the ${PROOF_ARG} branch is not the first thing _ready() does, returning at once: after the game is loaded it would be a run with no flashing notice`);
  if (/res:\/\/render\//.test(code(proof))) out.push(`${proof} loads something under res://render/: the sound proof must reach no match and no picture`);
  return out;
}
/** Problems that would make a desktop test build refuse to run (an array of strings; empty when every check holds). `o.files` overrides file texts by relative path (a test).
 *  `o.flashOnly`: only what keeps Reduce flashing locked (1 to 4), for the release check's one-mode record (flash/release-pass.mjs, RL-358); no network, preset, testers or feedback rule. */
export function routeProblems(root, o = {}) {
  const out = [];
  const read = (rel) => (o.files && rel in o.files ? o.files[rel] : (existsSync(join(root, rel)) ? readFileSync(join(root, rel), 'utf8') : null));
  // 1. the standing route scan (tools/site-routes.mjs, Legal's RL-195 condition (b) and RL-196): no flag, option, register, debug key, capture hook or word lifts the lock
  for (const m of scanRoutes(root)) out.push(`route scan: ${m}`);
  // 2. the lock is on and the capture hook is off in the tree being exported (RL-196's build-time fix)
  let feat = null;
  try { feat = JSON.parse(read('ui/data/features.json')).features; } catch { out.push('ui/data/features.json could not be read'); }
  if (feat) {
    if (feat.lock_reduce_flashing !== true) out.push('ui/data/features.json lock_reduce_flashing is not true: the desktop build must be locked (run `node tools/desktop-package.mjs lock` first; RL-203)');
    if (feat.capture_hook !== false) out.push('ui/data/features.json capture_hook is not false: the build-time capture hook must be off in a build players get (RL-196, RL-203)');
  }
  // 3. the six words
  const hud = read('ui/hud/ui_hud.gd');
  const words = hud ? /^const BYPASS_WORDS: Array = \[([^\]]*)\]/m.exec(hud) : null;
  const got = words ? [...words[1].matchAll(/"([^"]+)"/g)].map((x) => x[1]) : null;
  if (!got) out.push('ui/hud/ui_hud.gd: BYPASS_WORDS could not be read (the six words that start a run with no notice are not where the check looks for them)');
  else if (got.join(',') !== SIX_WORDS.join(',')) out.push(`ui/hud/ui_hud.gd BYPASS_WORDS is [${got.join(', ')}], the reviewed six are [${SIX_WORDS.join(', ')}]: a changed word is a new review (RL-203)`);
  //    and a locked build without the capture hook refuses all of them, on a desktop too (RL-206): bypass_allowed() must open with the lock test and `return false`
  if (hud && !/static func bypass_allowed\(\) -> bool:\r?\n[ \t]*if UiData\.rf_locked\(\) and not UiData\.feature\("capture_hook"\):\r?\n[ \t]*return false\r?\n/.test(hud)) out.push('ui/hud/ui_hud.gd: bypass_allowed() does not begin `if UiData.rf_locked() and not UiData.feature("capture_hook"):` then `return false`: on a desktop the six words would skip the flashing notice in a locked build (RL-206)');
  // 3b. the sound proof (A-AUDIO-04; the EP's tripwire, 2026-11-25): `-- --audio-proof` is no skip switch only because its branch is the FIRST thing the game's entry does and returns before the game is loaded.
  //     Moved later it would be a run that reaches the match with no notice shown, so the branch's place is held, no other script reads the argument, and the proof loads nothing of the game's picture.
  for (const m of audioProofProblems(read, packedScripts(root, o))) out.push(m);
  // 4. the capture hook can never attach off the web, and the six words and every other argument reach no write of the lock, the option, the register or the debug key:
  //    the only statement that reads an argument and also names a flash word is the hook's own guarded line
  const files = packedScripts(root, o);
  for (const rel of files) {
    const text = read(rel);
    if (text === null) continue;
    const lines = text.split(String.fromCharCode(10));
    for (let i = 0; i < lines.length; i++) {
      if (!ARG_READS.test(lines[i]) || /^\s*#/.test(lines[i])) continue;
      const ind = /^\t*/.exec(lines[i])[0].length;
      let block = lines[i];
      if (/:\s*(#.*)?$/.test(lines[i])) for (let j = i + 1; j < lines.length; j++) { const l = lines[j]; if (l.trim() === '') continue; if (/^\t*/.exec(l)[0].length <= ind) break; block += String.fromCharCode(10) + l; }
      if (!LIFT.test(block)) continue;
      out.push(`${rel}:${i + 1} reads a command-line or page argument in a statement whose block writes the lock, the option, the register or a debug key (${lines[i].trim().slice(0, 70)}): a flag could reach normal mode`);
    }
  }
  //    and no packed script (a demo or a test scene a player could name on the command line) switches the lock off
  for (const rel of files) {
    const text = read(rel);
    if (text === null) continue;
    text.split(String.fromCharCode(10)).forEach((l, i) => { if (/set_feature\(\s*"lock_reduce_flashing"\s*,\s*(false|null)/.test(l)) out.push(`${rel}:${i + 1} switches the lock off (${l.trim().slice(0, 70)}) in a script that is packed`); });
  }
  // 4b. Legal's RL-469 (b): the flashing notice is skipped only by the capture path (tools/flash/flash_worst.gd, never packed: tools/ is in NEVER_PACKED). In what IS packed, every write of the notice's switch
  //     (UiHud.notice_auto =) must sit in a branch that asks UiHud.bypass_allowed(), which a locked build (every build players get) answers "no" to, however the argument, setting or file arrives.
  for (const rel of files) {
    const text = read(rel);
    if (text === null) continue;
    const lines = text.split(String.fromCharCode(10));
    for (let i = 0; i < lines.length; i++) {
      const code = lines[i].replace(/#.*$/, '');
      if (!/\bnotice_auto\s*=(?!=)/.test(code)) continue;
      const ind = /^\t*/.exec(lines[i])[0].length;
      let guard = '';
      for (let j = i - 1; j >= 0; j--) { const l = lines[j]; if (l.trim() === '' || /^\s*#/.test(l)) continue; if (/^\t*/.exec(l)[0].length < ind) { guard = l; break; } }
      if (!/\bUiHud\.bypass_allowed\(\)|\bbypass_allowed\(\)/.test(guard)) out.push(`${rel}:${i + 1} writes notice_auto (${lines[i].trim().slice(0, 60)}) outside a branch that asks bypass_allowed(): a command-line word, a setting or a demo scene could skip the flashing notice in a build players get (Legal RL-469 (b))`);
    }
  }
  if (o.flashOnly) return out;
  // 5. no network, no online play in what is packed (RL-204 condition 1): no network class in any packed script, nothing from res://net, net/ excluded from every desktop preset
  //    and play over a network is off or absent in a build that packs no network code (RL-374 (2))
  for (const sw of NET_SWITCHES) if (feat && feat[sw] !== undefined && feat[sw] !== false) out.push(`ui/data/features.json ${sw} is on: play over a network is off or absent in every build without net/ (RL-374, RL-508)`);
  const lan = lanProblems(read, files);
  out.push(...lan.problems);
  const own = netClassNames(root);
  const ownRx = own.length ? new RegExp(`\\b(${own.join('|')})\\b`) : null;
  for (const rel of files) { const t = read(rel); if (t === null) continue; t.split(String.fromCharCode(10)).forEach((l, i) => { if (!/^\s*#/.test(l) && !(rel === LAN_FILE && i === lan.allowed) && (NET_TOKENS.test(l) || ownRx?.test(codeOfLine(l)))) out.push(`${rel}:${i + 1} names a network class or res://net (${l.trim().slice(0, 60)}): the privacy line says the game makes no network connection`); }); }
  //    and no other packed text file holds a path into net/ (RL-374 (1): "any other res://net text, in any file")
  for (const rel of new Set([...packedFiles(root, o, /\.(tscn|tres|json|cfg|gdshader|gdshaderinc)$/), ...Object.keys(o.files || {}).filter((k) => /\.(tscn|tres|json|cfg|gdshader)$/.test(k))])) {
    const t = rel === 'export_presets.cfg' ? null : read(rel);
    if (t === null || !t.includes('res://net')) continue;
    t.split(String.fromCharCode(10)).forEach((l, i) => { if (/res:\/\/net\b/.test(l)) out.push(`${rel}:${i + 1} names res://net (${l.trim().slice(0, 60)}): the privacy line says the game makes no network connection`); });
  }
  const proj = read('project.godot');
  if (proj && /res:\/\/net\b/.test(proj)) out.push('project.godot names res://net (an autoload or a setting): online play would be loaded at start');
  const presets = presetsOf(o.presets ?? read('export_presets.cfg') ?? '');
  for (const name of ['Windows Desktop', 'Linux', 'macOS']) {
    const p = presets.find((x) => x.name === name);
    if (!p) out.push(`export_presets.cfg has no "${name}" preset`);
    else if (!p.exclude.includes('net/*')) out.push(`export_presets.cfg: the "${name}" preset does not exclude net/* (online play stays out of the package: RL-204 condition 1)`);
  }
  //    and the records that never ship are excluded by every preset, the web one too
  for (const name of ['Web', 'Windows Desktop', 'Linux', 'macOS']) {
    const p = presets.find((x) => x.name === name);
    for (const d of NEVER_PACKED) if (p && !p.exclude.includes(`${d}/*`)) out.push(`export_presets.cfg: the "${name}" preset does not exclude ${d}/* (those records never ship)`);
  }
  //    and the render checks and tools stay out of the desktop packages: a file in those folders is excluded by name or pattern, or it is one the game itself loads
  for (const name of ['Windows Desktop', 'Linux', 'macOS']) {
    const p = presets.find((x) => x.name === name);
    if (p) out.push(...renderToolProblems(root, name, p.exclude));
  }
  // 5b. the testers' package (path to Alpha 1 job 14): with o.testers true the flag must be on in this tree and the menu must hide every row testers cannot use; with false the flag must be off (Orb's own build shows every row)
  if (o.testers !== undefined) {
    let tfeat = null, modes = null;
    try { tfeat = JSON.parse(read('ui/data/features.json')).features; } catch { /* reported above */ }
    try { modes = JSON.parse(read('ui/data/modes.json')); } catch { out.push('ui/data/modes.json could not be read'); }
    if (tfeat) {
      if (typeof tfeat.testers_package !== 'boolean') out.push('ui/data/features.json has no true or false testers_package');
      else if (o.testers && tfeat.testers_package !== true) out.push("ui/data/features.json testers_package is not true: this is the testers' package, and the rows testers cannot use would be shown (run `node tools/desktop-package.mjs testers` first)");
      else if (!o.testers && tfeat.testers_package !== false) out.push("ui/data/features.json testers_package is true in a build that is not the testers' package: Orb's own build shows every row");
    }
    if (modes) for (const p of testersMenu(modes, o.testers === true).problems) out.push(p);
  }
  // 6. Legal's RL-262 (both audiences): the feedback panel's Send step must not point at a public issue: ui/data/send.json `_target` is none, mailto or form, never github (a PUBLIC issue)
  const send = read('ui/data/send.json');
  if (send === null) out.push('ui/data/send.json is missing (the feedback target is read from it: RL-262)');
  else {
    let tgt = null;
    try { tgt = JSON.parse(send)._target; } catch { out.push('ui/data/send.json is not valid JSON'); }
    if (tgt !== null && !['none', 'mailto', 'form'].includes(String(tgt))) out.push(`ui/data/send.json: _target is "${tgt}": a desktop build's feedback goes nowhere public (none, mailto or form; RL-262)`);
  }
  return out;
}

/** The testers' package (Tools, 2026-11-23; path to Alpha 1 job 14): sets testers_package true in <root>/ui/data/features.json, which hides the mode rows whose `testers` is false in ui/data/modes.json
 *  (ui/core/ui_modes.gd; docs/ui/menus-a1.md section 4: "Tools' package build sets it"). Returns true when it changed the file. Needs the same scratch tree the lock does. */
export function setTestersPackage(root) {
  const ff = join(root, 'ui', 'data', 'features.json');
  const txt = readFileSync(ff, 'utf8');
  if (!/"testers_package"\s*:/.test(txt)) throw new Error(`${ff} has no testers_package: this commit is older than UI's menus`);
  if (/"testers_package"\s*:\s*true/.test(txt)) return false;
  writeFileSync(ff, txt.replace(/"testers_package"\s*:\s*false/, '"testers_package": true'));
  return true;
}

/** What the testers' menu shows, from modes.json and the flag: { shown: [ids], hidden: [ids], problems }. `testers` is the flag as the tree holds it. Pure. */
export function testersMenu(modes, testers) {
  const rows = Array.isArray(modes && modes.modes) ? modes.modes : [];
  const hidden = rows.filter((m) => m && m.testers === false).map((m) => m.id);
  const shown = rows.filter((m) => !(testers && m && m.testers === false)).map((m) => m.id);
  const problems = [];
  if (!rows.length) problems.push('ui/data/modes.json has no rows');
  for (const m of rows) if (typeof m.testers !== 'boolean') problems.push(`ui/data/modes.json: the row "${m.id}" has no true or false testers flag: the testers' menu cannot tell whether to show it`);
  if (testers) for (const id of hidden) if (shown.includes(id)) problems.push(`the testers' menu would show "${id}", which testers cannot use`);
  return { shown, hidden, problems };
}

/** The scripts a desktop preset packs: every .gd under the root except the preset's own exclude globs and net/ (checked apart). */
function packedScripts(root, o = {}) {
  return packedFiles(root, o, /\.gd$/);
}
function packedFiles(root, o, want) {
  const presets = presetsOf(o.presets ?? (existsSync(join(root, 'export_presets.cfg')) ? readFileSync(join(root, 'export_presets.cfg'), 'utf8') : ''));
  const globs = [...(presets.find((x) => x.name === 'Windows Desktop')?.exclude ?? []), '.godot/*', '.git/*', 'net/*'];
  const rx = globs.map(globToRegex);
  const files = [];
  const walkDir = (d) => {
    for (const e of readdirSync(join(root, d), { withFileTypes: true })) {
      const rel = d ? `${d}/${e.name}` : e.name;
      if (rx.some((r) => r.test(rel + (e.isDirectory() ? '/' : '')))) continue;
      if (e.isDirectory() && existsSync(join(root, rel, '.gdignore'))) continue;   // the engine skips a folder with a .gdignore (homework/, art/): its scripts are not in the pack, and a local checkout holds kept builds there (A-TOOLS-01, 2026-11-14)
      if (e.isDirectory() && e.name.startsWith('.')) continue;   // the engine does not scan a dot folder
      if (e.isDirectory()) walkDir(rel); else if (want.test(e.name)) files.push(rel);
    }
  };
  walkDir('');
  return files;
}

/** What an unpacked archive holds beside the package folder: nothing may (a file added next to the folder never reaches the folder check). One plain line a name. */
export function besideProblems(root, folder) {
  return readdirSync(root).filter((n) => n !== folder).sort().map((n) => `${n} is in the archive beside the package folder "${folder}": nothing but that folder may be in it (Legal RL-320)`);
}

const ASTC_KEY = 'textures/vram_compression/import_etc2_astc';
/** Sets textures/vram_compression/import_etc2_astc=true under [rendering] in <root>/project.godot: Godot refuses a universal or arm64 macOS export without it. The game imports no textures, so
 *  nothing else changes. Done to the CI checkout only, so project.godot in the repository (a flash-set trigger, RL-128) stays as it is. Returns true when it changed the file. */
export function enableAstcImport(root) {
  const f = join(root, 'project.godot');
  const txt = readFileSync(f, 'utf8');
  if (new RegExp(`^${ASTC_KEY}\\s*=\\s*true\\s*$`, 'm').test(txt)) return false;
  const nl = txt.includes('\r\n') ? '\r\n' : '\n';
  const line = `${ASTC_KEY}=true`;
  const existing = new RegExp(`^${ASTC_KEY}\\s*=.*$`, 'm');
  if (existing.test(txt)) { writeFileSync(f, txt.replace(existing, line)); return true; }
  const head = /^\[rendering\][ \t]*$/m.exec(txt);
  if (!head) { writeFileSync(f, txt.replace(/\s*$/, '') + `${nl}${nl}[rendering]${nl}${nl}${line}${nl}`); return true; }
  const at = head.index + head[0].length;
  writeFileSync(f, txt.slice(0, at) + nl + line + txt.slice(at));
  return true;
}

const walk = (dir, base = dir, out = []) => { for (const e of readdirSync(dir, { withFileTypes: true })) { const p = join(dir, e.name); if (e.isDirectory()) walk(p, base, out); else out.push(p.slice(base.length + 1).split(sep).join('/')); } return out; };
const head = (file, n) => { const b = readFileSync(file); return b.subarray(0, n); };
const tail = (file, n) => { const b = readFileSync(file); return b.subarray(Math.max(0, b.length - n)); };

// The manifest of a package folder (Legal RL-320 (1), 2026-12-01: "the package check refuses" an added override.cfg, script or pack; until now verifyDir let an extra file pass). A Windows or Linux package is
// the program and the text files and nothing else; a Mac package is the app folder and the text files. The permission page (RL-265) belongs to the testers' package only.
export const TEXT_FILES = ['README.txt', 'NOTICES.txt', 'build_info.json'];
// The friend's note, packed beside the README: everything from its own first heading, so the part written for Orb stays out.
export const NOTE_FILE = 'NOTE.txt';
export const NOTE_LINE = 'Before you start, read NOTE.txt, which is beside this file.';
const NOTE_START = '# Orb Combat EX: read this first';
export const noteSource = (platform) => `docs/legal/friend-note${platform === 'windows' ? '' : platform === 'macos' ? '-mac' : '-linux'}.md`;
export function noteText(md) {
  const i = md.indexOf(NOTE_START);
  if (i < 0) throw new Error("the friend's note has lost its first heading: nothing is packed");
  return md.slice(i).replace(/\r/g, '');
}
/** The files a package folder of this platform may hold at its top (the Mac's app folder is checked below). `testers` false or undefined: no permission page; true: the page. Pure. */
export function manifestOf(platform, testers, online = false) {
  return [...TEXT_FILES, ...(testers ? [PERMISSION_FILE] : []), ...(platform === 'macos' ? [] : [NAMES[platform]]), ...(online && platform !== 'macos' ? [ADDON_LIBS[platform]] : [])];
}
/** What each kind of extra file does, in the words a refusal carries. Pure. */
function extraWhy(rel, expectedPck) {
  const base = rel.split('/').pop().toLowerCase();
  if (base === 'override.cfg') return 'override.cfg makes the program load any script it names, so whoever adds it changes the program (Legal RL-320)';
  if (base.endsWith('.pck') || base.endsWith('.zip')) return `a ${base.endsWith('.zip') ? 'zip' : 'pack'} beside the program can replace the game's data${expectedPck ? '' : ' (the one pack is inside the program)'} (Legal RL-320)`;
  if (/\.(gd|gdc|gdscript|cs|dll|so|dylib|gdextension|bat|cmd|ps1|sh|vbs|js|exe|scpt)$/.test(base)) return 'it is a script or a program the package does not hold (Legal RL-320)';
  return "it is not in the package's manifest";
}
/** The files of a package folder (`files`: paths with forward slashes, below the folder) that the manifest does not hold, each with why. Empty when the folder holds exactly what it should. A Mac app's own parts
 *  (Info.plist, the executable, its pack, the signature, the icons) are the app's manifest; inside the app only a script, an override.cfg, a program or another pack is refused. Pure. */
export function extraFileProblems(platform, files, o = {}) {
  const ok = new Set(manifestOf(platform, o.testers === true || o.testers === undefined, o.online === true));
  if (o.friend) ok.add(NOTE_FILE);
  if (o.testers === false) ok.delete(PERMISSION_FILE);
  const app = `${NAMES.macos}/Contents/`, appOk = ['Info.plist', 'PkgInfo', 'MacOS/Orb Combat EX', 'Resources/Orb Combat EX.pck'];
  const out = [];
  for (const f of files) {
    if (ok.has(f)) continue;
    if (platform === 'macos' && f.startsWith(app)) {
      const inner = f.slice(app.length);
      if (appOk.includes(inner) || inner.startsWith('_CodeSignature/') || /^Resources\/[^/]+\.icns$/.test(inner)) continue;
      // an online build's add-on: its own framework's library, description and signature, and no other file of that folder
      const fw = `Frameworks/${ADDON_FRAMEWORK}/`, part = inner.startsWith(fw) ? inner.slice(fw.length) : null;
      if (o.online === true && part !== null && (part === ADDON_DYLIB || part === 'Resources/Info.plist' || part.startsWith('_CodeSignature/'))) continue;
      if (extraWhy(f, true) !== "it is not in the package's manifest") out.push(`${f} is in the app but not part of it: ${extraWhy(f, true)}`);
      continue;
    }
    out.push(`${f} is in the package folder but not in its manifest: ${extraWhy(f, platform !== 'macos')}`);
  }
  return out;
}

/** Problems with an unpacked package folder (an array; empty when it holds). `o.commit` demands that commit; `o.locked` true/false demands the lock state; undefined does not check it. */
export function verifyDir(platform, dir, o = {}) {
  const out = [];
  if (!PLATFORMS.includes(platform)) return [`platform "${platform}" is not one of ${PLATFORMS.join(', ')}`];
  if (!existsSync(dir)) return [`${dir} does not exist`];
  const files = walk(dir);
  const has = (f) => files.includes(f);
  out.push(...extraFileProblems(platform, files, { testers: o.testers, online: o.online, friend: Boolean(o.notice?.friend) }));   // an added override.cfg, script or pack is refused (RL-320 (1))
  // two kinds of package may be online: Orb's own Windows build (RL-509) and the friend's copy, which is a testers' package with the friend's words (RL-424, RL-425). Every other one is refused as before
  const friendNet = o.online === true && o.friend === true && o.testers === true && !o.private;
  if (o.online) {
    if (!friendNet && (platform !== 'windows' || !o.private || o.testers || o.friend)) out.push("only Orb's own Windows package may be checked as an online build (RL-509), or the friend's copy checked as one (--friend --testers, never ORB-PRIVATE: RL-425)");
    if (!has(ADDON_LIBS[platform])) out.push(`${ADDON_LIBS[platform]} is not ${platform === 'macos' ? 'inside the app' : 'beside the program'}: the online add-on did not go in`);
  }
  for (const f of ['README.txt', 'NOTICES.txt', 'build_info.json']) if (!has(f)) out.push(`${f} is missing from the package`);
  if (o.notice?.friend) {
    if (has('README.txt') && !readFileSync(join(dir, 'README.txt'), 'utf8').includes(NOTE_LINE)) out.push('README.txt does not point to NOTE.txt');
    if (!has(NOTE_FILE)) out.push(`${NOTE_FILE} is missing from the package`);
    else if (readFileSync(join(dir, NOTE_FILE), 'utf8') !== noteText(readFileSync(join(REPO, noteSource(platform)), 'utf8'))) out.push(`${NOTE_FILE} is not this system's note word for word`);
  }
  let info = null;
  if (has('build_info.json')) {
    try { info = JSON.parse(readFileSync(join(dir, 'build_info.json'), 'utf8')); } catch { out.push('build_info.json is not valid JSON'); }
    if (info && !/^[0-9a-f]{7}$/.test(String(info.commit))) out.push(`build_info.json holds commit "${info.commit}", not a 7-digit commit`);
    if (info && !/^\d{4}-\d{2}-\d{2}$/.test(String(info.date))) out.push(`build_info.json holds date "${info.date}", not a date`);
    if (info && o.commit && !String(o.commit).toLowerCase().startsWith(String(info.commit))) out.push(`build_info.json names commit ${info.commit}, the build is of ${o.commit}`);
  }
  let notice = null;
  // an outside-testers package is read against the testers' own words (o.noticeObject: the self-test's, since the committed file is a draft until Orb has seen it)
  try { notice = o.noticeObject || activeNotice(HERE, o.notice || (o.testers ? TESTER_NOTICE : null)); if (o.friend) notice = friendNotice(notice, platform); } catch (e) { out.push(e.message); notice = null; }
  if (o.testers && notice) out.push(...testerShapeProblems(notice));
  if (o.testers && notice && !testerShapeProblems(notice).length && has('README.txt')) {
    const r = readFileSync(join(dir, 'README.txt'), 'utf8');
    for (const x of notice.tester.slice(0, 2)) if (!r.includes(`${x.h.toUpperCase()}\n${x.p}\n`)) out.push(`README.txt does not carry the "${x.h}" section word for word (RL-264)`);
    // the third section: Legal's words around the one line only Orb has, which must be filled and allowed
    const leaves = notice.tester[2], [before, after] = leaves.p.split(REPORT_SLOT);
    const head3 = `${leaves.h.toUpperCase()}\n`, i = r.indexOf(head3), para = i < 0 ? '' : r.slice(i + head3.length).split('\n')[0];
    if (/\[REPORT CHANNEL/i.test(r)) out.push('README.txt still holds the report-channel placeholder: an outside-testers package cannot be made before Orb\'s report channel exists (RL-264)');
    else if (!after || !para.startsWith(before) || !para.endsWith(after)) out.push(`README.txt does not carry the "${leaves.h}" section word for word (RL-264)`);
    else { const bad = channelProblem(para.slice(before.length, para.length - after.length)); if (bad) out.push(`README.txt: ${bad}`); }
    if (!r.includes(notice.credits)) out.push('README.txt does not carry the testers\' credits and licenses paragraph');
  }
  if (o.testers && notice && !testerShapeProblems(notice).length) {
    if (!has(PERMISSION_FILE)) out.push(`${PERMISSION_FILE} is missing from the package: the permission page ships beside README.txt (RL-265)`);
    else if (readFileSync(join(dir, PERMISSION_FILE), 'utf8').split('\r').join('') !== permissionText(notice)) out.push(`${PERMISSION_FILE} is not Legal's permission page word for word`);
  }
  if (o.testers && notice && notice.notices_header && has('NOTICES.txt') && !readFileSync(join(dir, 'NOTICES.txt'), 'utf8').startsWith(notice.notices_header)) out.push('NOTICES.txt does not start with the testers\' header paragraph (RL-264)');
  if (has('README.txt') && notice) {
    const r = readFileSync(join(dir, 'README.txt'), 'utf8');
    if (!r.includes(notice.gate.ai)) out.push('README.txt does not carry the AI line word for word');
    if (o.private) {
      if (!r.includes(SEIZURE_WARNING)) out.push('README.txt does not carry the short seizure warning word for word (an owner-private package: Legal RL-552)');
      if (notice.gate.blocks.some((b) => b.p && r.includes(b.p))) out.push("README.txt of an owner-private package still carries the site's older flashing paragraphs (RL-552 put the short warning in their place)");
    } else if (!notice.gate.blocks.every((b) => !b.p || r.includes(b.p))) out.push('README.txt does not carry the flashing notice word for word');
    if (info && !r.includes(`Commit ${info.commit}`)) out.push('README.txt does not name the commit of build_info.json');
    if (o.private && !r.includes(PRIVATE_LINE)) out.push('README.txt does not carry the ORB-PRIVATE line (an owner-private package says so: Legal RL-262)');
    if (!o.private && r.includes('ORB-PRIVATE')) out.push('README.txt carries the ORB-PRIVATE line but the package is not checked as owner-private (an outside package must never say it)');
    // Legal's RL-204 words, word for word, and the one sentence that must be gone
    const NL = String.fromCharCode(10);
    if (notice.friend) {
      if (!r.includes(`PRIVACY${NL}${notice.friend.privacy.join(NL)}${NL}`) || r.indexOf(`PRIVACY${NL}`) < r.indexOf('HOW THIS GAME WAS MADE')) out.push("README.txt does not carry the online copy's PRIVACY section (the online block, then the log files) word for word after HOW THIS GAME WAS MADE (RL-425)");
      if (r.includes(PRIVACY) || r.includes(PW4) || r.includes(PW5)) out.push('README.txt still holds a line that is untrue in an online copy (the desktop, report or download-service block: RL-425)');
    } else if (o.online) {
      if (!r.includes(`PRIVACY${NL}${PW7}${NL}${LOG_FILES}${NL}${NETWORK}${NL}`)) out.push("README.txt does not carry the online build's PRIVACY section (PW-7, the log files, the network paragraph) word for word (RL-509 (4))");
      if (r.includes(PRIVACY)) out.push('README.txt still holds the desktop line PW-1, which is untrue in a build that plays online (RL-509 (4))');
      if (!onlineRunLines().every((l) => r.includes(l))) out.push("README.txt does not carry the firewall lines: private networks only, and how to remove the permission (RL-509 (3))");
    } else {
      if (!r.includes(`PRIVACY${NL}${PRIVACY}${NL}`) || r.indexOf(`PRIVACY${NL}`) < r.indexOf('HOW THIS GAME WAS MADE')) out.push("README.txt does not carry Legal's PRIVACY section word for word after HOW THIS GAME WAS MADE (RL-204)");
      if (!r.includes(`PRIVACY${NL}${PRIVACY}${NL}${LOG_FILES}${NL}`)) out.push("README.txt does not carry Legal's log-files paragraph word for word as the PRIVACY section's second paragraph (RL-342)");
    }
    if (notice.friend && !runLines(platform, notice.friend).every((l) => r.includes(l))) out.push("README.txt does not carry the friend's run steps word for word (the Smart App Control, antivirus and firewall lines on Windows; the Mac's step 1 and its Terminal line: RL-430, RL-443)");
    if (platform === 'windows' && !r.includes(WINDOWS_WARN)) out.push("README.txt does not carry Legal's Windows warning sentences word for word (RL-204)");
    if (/exactly what the project built/i.test(r)) out.push('README.txt still says "exactly what the project built", an assurance Legal removed (RL-204)');
    if (platform === 'macos' && !r.includes(XATTR_LEAD)) out.push(`README.txt does not carry Legal's lead-in to the xattr step: "${XATTR_LEAD}" (RL-204)`);
    if (!r.includes(`${NL}${o.testers ? 'CREDITS AND LICENSES' : 'LICENSES'}${NL}`) || /LICENCES|licence/i.test(r)) out.push(`README.txt spells license the British way: the heading is ${o.testers ? 'CREDITS AND LICENSES' : 'LICENSES'} and the text "license" (RL-204, public strings are American)`);
    const bad = NO_ASSURANCE.filter((w) => new RegExp(`(^|[^A-Za-z-])${w}($|[^A-Za-z-])`, 'i').test(r));
    if (bad.length) out.push(`README.txt uses ${bad.map((w) => '"' + w + '"').join(', ')}: no assurance word may appear in the package (RL-204)`);
  }
  if (has('NOTICES.txt')) {
    const n = readFileSync(join(dir, 'NOTICES.txt'), 'utf8');
    if (!/Godot Engine/.test(n) || !/MIT License/.test(n) || !/Juan Linietsky/.test(n)) out.push('NOTICES.txt does not carry the Godot Engine licence and copyright');
    if (!/SIL Open Font License/.test(n)) out.push('NOTICES.txt does not carry the Open Sans licence');
    // the assurance words are scanned in the text we wrote around the licences; the licence texts themselves are other people's and stay as published (the MPL says "compliant" once)
    let own = o.friend || o.online ? n.split(WEBRTC_MARK)[0] : n;   // the add-on's licence texts are other people's, as published
    if (o.online) {
      const textsFile = join(HERE, 'webrtc-licenses.txt'), texts = existsSync(textsFile) ? readFileSync(textsFile, 'utf8').split('\r').join('') : '';
      if (!n.includes(WEBRTC_NOTICE)) out.push("NOTICES.txt does not carry the online add-on's block word for word (RL-509 (2))");
      if (!texts || !n.includes(`${WEBRTC_MARK}\n\n${texts}`) || textsProblems(texts).length) out.push("NOTICES.txt does not carry the online add-on's full license texts, word for word (RL-509 (2))");
    }
    if (o.friend && !n.includes(WEBRTC_NOTICE)) out.push("NOTICES.txt does not carry the online add-on's block word for word (RL-428)");
    try {
      const lic = JSON.parse(readFileSync(join(HERE, 'site-licences.json'), 'utf8'));
      for (const body of [lic.license_text, ...Object.values(lic.licenses || {})]) if (typeof body === 'string' && body) own = own.split(body).join('');
    } catch { /* the framing check below then runs on the whole file */ }
    const badN = NO_ASSURANCE.filter((w) => new RegExp(`(^|[^A-Za-z-])${w}($|[^A-Za-z-])`, 'i').test(own));
    if (badN.length) out.push(`NOTICES.txt uses ${badN.map((w) => '"' + w + '"').join(', ')} outside the licence texts (RL-204)`);
  }
  // the game: where it is, its magic, and the pck (then, below, the notices owed for what that pck holds)
  let lockHolder = null;
  if (platform === 'windows' || platform === 'linux') {
    const f = NAMES[platform];
    if (!has(f)) out.push(`${f} is missing from the package`);
    else {
      const p = join(dir, f), size = statSync(p).size;
      const magic = head(p, 4);
      if (platform === 'windows' && !(magic[0] === 0x4d && magic[1] === 0x5a)) out.push(`${f} does not start with the PE signature "MZ"`);
      if (platform === 'linux' && !(magic[0] === 0x7f && magic.toString('latin1', 1, 4) === 'ELF')) out.push(`${f} does not start with the ELF signature`);
      if (tail(p, 4).toString('latin1') !== 'GDPC') out.push(`${f} does not end with the embedded pck's GDPC footer: the game's data is not inside it`);
      if (size < (o.minBytes ?? 40e6)) out.push(`${f} is only ${size} bytes: smaller than any template plus the game`);
      if (platform === 'linux' && (statSync(p).mode & 0o111) === 0 && process.platform !== 'win32') out.push(`${f} has no executable bit in the unpacked folder`);
      lockHolder = p;
    }
  } else {
    const app = NAMES.macos, base = `${app}/Contents`;
    for (const f of [`${base}/Info.plist`, `${base}/MacOS/Orb Combat EX`, `${base}/Resources/Orb Combat EX.pck`]) if (!has(f)) out.push(`${f} is missing from the package`);
    if (!files.some((f) => f.startsWith(`${base}/_CodeSignature/`))) out.push('the app has no _CodeSignature (an Apple silicon Mac will not run an unsigned binary at all; the ad-hoc signature is what lets "Open Anyway" work)');
    if (has(`${base}/MacOS/Orb Combat EX`)) {
      const p = join(dir, `${base}/MacOS/Orb Combat EX`), m = head(p, 8);
      const fat = m.readUInt32BE(0) === 0xcafebabe;
      if (!fat || m.readUInt32BE(4) < 2) out.push('the executable is not a universal (fat) Mach-O with both an Intel and an Apple silicon slice');
      if ((statSync(p).mode & 0o111) === 0 && process.platform !== 'win32') out.push('the app executable has no executable bit in the unpacked folder');
    }
    if (has(`${base}/Resources/Orb Combat EX.pck`)) {
      const p = join(dir, `${base}/Resources/Orb Combat EX.pck`);
      if (head(p, 4).toString('latin1') !== 'GDPC') out.push('the app\'s pck does not start with GDPC');
      lockHolder = p;
    }
    if (has(`${base}/Info.plist`)) {
      const plist = readFileSync(join(dir, `${base}/Info.plist`), 'utf8');
      if (!/CFBundleIdentifier<\/key>\s*<string>[A-Za-z0-9.-]+<\/string>/.test(plist)) out.push('Info.plist has no bundle identifier');
      if (!/<key>LSMinimumSystemVersionByArchitecture/.test(plist)) out.push('Info.plist has no minimum macOS version per architecture');
    }
  }
  if (lockHolder) {
    const b = readFileSync(lockHolder).toString('latin1');
    // the privacy line is true only while the build makes no network connection (RL-204 condition 1): no net/ script is in the package, so no host, join or spectate path exists in it
    if (!/res:[/][/](ui|render|sim)[/]/.test(b)) out.push("the package's file list could not be read (no res://ui, render or sim path in it), so the check that no online-play script is packed proves nothing");
    // RL-342: the network paragraph is in the README exactly when the program packs the network, and then as the third paragraph
    const said = has('README.txt') ? readFileSync(join(dir, 'README.txt'), 'utf8') : '';
    if (friendNet) {
      // the friend's online copy says PW-7 (checked above) in place of the home-network paragraph, which would be untrue in it, and has no home-network mode; its pack's file list is checked below
      if (said.includes(NETWORK)) out.push("README.txt of the friend's online copy carries the home-network paragraph, which is untrue in it: PW-7 takes its place (RL-425)");
      if (/"lan_play"\s*:\s*true/.test(b)) out.push("the friend's copy says lan_play true: it has no home-network mode (RL-339, RL-455)");
    } else {
      if (b.includes('res://net/') && !said.includes(`${LOG_FILES}\n${NETWORK}\n`)) out.push("the package packs the network, and README.txt does not carry Legal's network paragraph after the log-files paragraph (RL-342)");
      if (!b.includes('res://net/') && said.includes(NETWORK)) out.push('README.txt says this copy can connect to another PC, but the program holds no network (RL-342)');
      if (b.includes('res://net/')) out.push('the package carries scripts from res://net/ (online play): the privacy line says the game makes no network connection, so net/ must stay out of the export (exclude_filter "net/*")');
    }
    for (const sw of NET_SWITCHES) if (!b.includes('res://net/') && new RegExp(`"${sw}"\\s*:\\s*true`).test(b)) out.push(`the package carries features.${sw} true and no network code: play over a network is off in every package without net/ (RL-374, RL-508)`);
    if (o.online && !b.includes(LICENCE_POINTER)) out.push("the in-game licenses page does not point to NOTICES.txt (RL-509 (2))");
    if (!has(ADDON_DLL) && !(o.online && has(ADDON_LIBS[platform])) && /"online_play"\s*:\s*true/.test(b)) out.push('the package carries features.online_play true and no online add-on: it is on only where the add-on and the network code are both packed (RL-509 (5))');
    // RL-196's build-time fix: the capture hook is a feature of the measurement export only
    if (/"capture_hook"\s*:\s*true/.test(b)) out.push('the package carries features.capture_hook true: the capture hook (and window.__flashcap) would be attachable in it (RL-196)');
  }
  // the project's records are in no package: read from the pack's own file list
  if (lockHolder) {
    let paths = null;
    try { paths = packPaths(readFileSync(lockHolder)); } catch (e) { out.push(`the package's pack list could not be read (${e.message}), so nothing proves that no file under ${NEVER_PACKED.join('/, ')}/ is in it`); }
    const addOn = (paths || []).filter((p) => /^(res:\/\/)?addons\/webrtc_native\//i.test(p));
    if (friendNet && paths) out.push(...netPackProblems(paths));
    if (!o.online && addOn.length) out.push(`the package holds ${addOn[0]}: the online add-on goes only into Orb's own online build (RL-509 (1))`);
    for (const d of paths ? NEVER_PACKED : []) {
      const rx = new RegExp(`^(res://)?${d}/`, 'i'), held = paths.filter((p) => rx.test(p));
      if (held.length) out.push(`the package holds ${held.length} file${held.length === 1 ? '' : 's'} under ${d}/ (${held[0]}): those records never ship, and export_presets.cfg excludes ${d}/* in every preset`);
    }
    if (o.friend && paths) { const music = musicInPack(paths); if (music.length) out.push(`the package holds ${music.length} music file(s) (${music[0]}): the friend's copy ships no music (the two folders are excluded from its export)`); }
  }
  if (lockHolder && o.locked !== undefined) {
    const b = readFileSync(lockHolder).toString('latin1');
    const on = LOCK_ON.test(b), off = LOCK_OFF.test(b);
    if (!on && !off) out.push('the package holds no ui/data/features.json lock_reduce_flashing: cannot tell whether Reduce flashing is locked');
    else if (o.locked && !on) out.push('Reduce flashing is NOT locked on in this package (features.json says lock_reduce_flashing false), but the notice in README.txt says it cannot be turned off');
    else if (!o.locked && !off) out.push('Reduce flashing is locked in this package, expected unlocked');
  }
  // the testers' package, read from the package's own data (path to Alpha 1 job 14): testers_package true, and modes.json's rows with testers false are the ones that flag hides
  if (lockHolder && o.testers !== undefined) {
    const b = readFileSync(lockHolder).toString('latin1');
    const on = /"testers_package"\s*:\s*true/.test(b), off = /"testers_package"\s*:\s*false/.test(b);
    if (!on && !off) out.push('the package holds no ui/data/features.json testers_package: cannot tell whether the testers\' menu hides the modes they cannot use');
    else if (o.testers && !on) out.push("this is the testers' package, but its features.json says testers_package false: the modes testers cannot use (the campaign, the network row) would be listed");
    else if (!o.testers && !off) out.push("testers_package is true in this package, which is not the testers' package: Orb's own build shows every row");
    if (o.testers && !/"testers"\s*:\s*false/.test(b)) out.push('the package holds no mode row with testers false: the flag would hide nothing (ui/data/modes.json is not in the package, or every row is open)');
    // developer keys (Legal RL-308, G7): they change what is drawn in ways the readings did not cover, so a testers' package must say dev_keys false in its OWN packed data. No row is refused too:
    // a game from before the row had the keys live in every build. Orb's own build may have them on.
    if (o.testers) {
      if (/"dev_keys"\s*:\s*true/.test(b)) out.push("this is the testers' package, but its features.json says dev_keys true: the developer keys would be live in it (RL-308, G7)");
      else if (!/"dev_keys"\s*:\s*false/.test(b)) out.push("the package holds no ui/data/features.json dev_keys: cannot tell whether the developer keys are off, and a testers' package must say they are (RL-308, G7)");
    }
  }
  // other people's code the program holds, and the notices owed for it (RL-289, RL-292): read from the program itself, so no build route can leave them out
  if (lockHolder) {
    const held = inProgram(readFileSync(lockHolder), o.snippets || loadSnippets());
    if (held.length) out.push(...noticeProblems(held, has('NOTICES.txt') ? readFileSync(join(dir, 'NOTICES.txt'), 'utf8') : '', { testers: !!o.testers }));
  }
  return out;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  const cmd = args[0];
  const opt = (n) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : undefined; };
  const usage = () => { console.error('usage: node tools/desktop-package.mjs text --platform <windows|linux|macos> --out <dir> [--build-info <file>]  |  lock --root <tree>  |  testers --root <tree>  |  astc --root <tree>  |  routes --root <tree>  |  verify --platform <p> --dir <dir> [--commit <sha>] [--locked|--unlocked]'); process.exit(2); };
  const platform = opt('--platform');
  try {
    if (cmd === 'text') {
      if (!PLATFORMS.includes(platform) || !opt('--out')) usage();
      const out = resolve(opt('--out'));
      const infoFile = opt('--build-info') ? resolve(opt('--build-info')) : join(REPO, 'build_info.json');
      let info;
      try { info = JSON.parse(readFileSync(infoFile, 'utf8')); } catch (e) { throw new Error(`${infoFile} could not be read (node tools/write-build-info.mjs first): ${e.message}`); }
      const lic = JSON.parse(readFileSync(join(HERE, 'site-licences.json'), 'utf8'));
      const testers = args.includes('--testers');
      if (args.includes('--friend') && !testers) throw new Error("--friend is a testers' package: give --testers too");
      const online = args.includes('--online');
      if (online && (testers || !args.includes('--private') || !args.includes('--net'))) throw new Error("--online is Orb's own build that packs the network: give --private and --net, never --testers (RL-509)");
      if (testers && (args.includes('--private') || opt('--notice'))) throw new Error('--testers takes no --private and no --notice: an outside-testers package carries the testers\' own words');
      // both refusals come before any file is written: a draft notice, then a report channel that is missing or still the placeholder
      const words = testers ? fillChannel(activeNotice(HERE, TESTER_NOTICE), readChannel(opt('--channel-file') ? resolve(opt('--channel-file')) : undefined)) : activeNotice(HERE, opt('--notice') || null);
      mkdirSync(out, { recursive: true });
      const said = args.includes('--friend') ? friendNotice(words, platform) : words;
      writeFileSync(join(out, 'README.txt'), readmeText(platform, said, info, { private: args.includes('--private'), net: args.includes('--net'), online }));
      // other people's code that the tree being packaged holds (the tree is the one build_info.json was written in)
      const root = existsSync(join(dirname(infoFile), 'render')) ? dirname(infoFile) : REPO;
      const found = inTree(root);
      const held = loadSnippets().filter((r) => found.get(r.id).length);
      const textsFile = join(root, WEBRTC_TEXTS), addOn = args.includes('--friend') || online ? [WEBRTC_NOTICE, ...(existsSync(textsFile) ? [`${WEBRTC_MARK}\n\n${readFileSync(textsFile, 'utf8').split('\r').join('')}`] : [])] : [];
      if (online && addOn.length !== 2) throw new Error(`the tree has no ${WEBRTC_TEXTS}: the online add-on does not travel without its license texts (RL-509 (2))`);
      writeFileSync(join(out, 'NOTICES.txt'), noticesText(lic, words.notices_header || null, [noticeSection(held), ...addOn].filter(Boolean).join('\n\n')));
      if (testers) writeFileSync(join(out, PERMISSION_FILE), permissionText(said));
      if (said.friend) writeFileSync(join(out, NOTE_FILE), noteText(readFileSync(join(REPO, noteSource(platform)), 'utf8')));
      writeFileSync(join(out, 'build_info.json'), JSON.stringify(info) + '\n');
      console.log(`desktop package: README.txt, NOTICES.txt and build_info.json (${info.commit}, ${info.date}) written to ${out} for ${platform}`);
    } else if (cmd === 'routes') {
      const root = opt('--root') ? resolve(opt('--root')) : null;
      if (!root) usage();
      const problems = routeProblems(root, { testers: args.includes('--testers') ? true : args.includes('--no-testers') ? false : undefined });
      if (problems.length) { for (const p of problems) console.error(`desktop routes check FAILED: ${p}`); process.exit(1); }
      console.log('desktop routes check ok: the route scan is clean; the lock is true and the capture hook false in features.json; the six bypass words are the reviewed ones and reach no write of the lock; no command-line or page argument reaches the option, the register or a debug key; the sound proof argument returns before the game is loaded; no network class is packed and net/ is excluded from the three desktop presets.');
    } else if (cmd === 'astc') {
      const root = opt('--root') ? resolve(opt('--root')) : null;
      if (!root) usage();
      const refused = lockGuard(root);
      if (refused) throw new Error(refused.replace('ui/data/features.json', 'project.godot'));
      console.log(enableAstcImport(root) ? `${ASTC_KEY}=true set in ${root}/project.godot` : 'ETC2/ASTC import was already on');
    } else if (cmd === 'version') {
      const root = opt('--root') ? resolve(opt('--root')) : null;
      if (!root) usage();
      const refused = lockGuard(root);
      if (refused) throw new Error(refused.replace('ui/data/features.json', 'export_presets.cfg'));
      const set = setVersionFields(root, JSON.parse(readFileSync(join(root, 'tools', 'version.json'), 'utf8')));
      console.log(set.length ? `version fields set in ${root}/export_presets.cfg: ${set.join(', ')}` : 'the version fields already held the version');
    } else if (cmd === 'testers') {
      const root = opt('--root') ? resolve(opt('--root')) : null;
      if (!root) usage();
      const refused = lockGuard(root);
      if (refused) throw new Error(refused.replace('ui/data/features.json', 'ui/data/features.json (testers_package)'));
      console.log(setTestersPackage(root) ? `testers_package set true in ${root}/ui/data/features.json` : 'testers_package was already true');
    } else if (cmd === 'lock') {
      const root = opt('--root') ? resolve(opt('--root')) : null;
      if (!root) usage();
      const refused = lockGuard(root);
      if (refused) throw new Error(refused);
      console.log(lockReduceFlashing(root) ? `lock_reduce_flashing set true in ${root}/ui/data/features.json` : 'lock_reduce_flashing was already true');
    } else if (cmd === 'verify') {
      if (!PLATFORMS.includes(platform) || !opt('--dir')) usage();
      const problems = verifyDir(platform, resolve(opt('--dir')), { commit: opt('--commit'), notice: opt('--notice') || null, private: args.includes('--private'), testers: args.includes('--testers') ? true : args.includes('--no-testers') ? false : undefined, online: args.includes('--online'), friend: args.includes('--friend'), locked: args.includes('--locked') ? true : args.includes('--unlocked') ? false : undefined });
      if (problems.length) { for (const p of problems) console.error(`desktop package FAILED (${platform}): ${p}`); process.exit(1); }
      console.log(`desktop package ok (${platform}): the files, the executable's magic bytes, the embedded pck, build_info.json, README.txt and NOTICES.txt hold.${platform === 'linux' ? '' : ` This was read, not run: a ${platform === 'windows' ? 'Windows' : 'macOS'} build cannot be started on this machine.`}`);
    } else usage();
  } catch (e) {
    console.error(`desktop package: ${e.message}`);
    process.exit(1);
  }
}
