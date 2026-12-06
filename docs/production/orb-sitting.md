# One sitting: everything only you can do (about 40 minutes)

Production Operations, 6 December 2026, for the Executive Producer to copy into Orb's homework. Written from Legal's report-server settings, the store-page checklist, the tester note and the two-pad checklist; nothing was run. Discord and itch.io move their menus, so a button may be named a little differently from what is written here: if a name doesn't match, look for the nearest one. Nothing here asks you to judge anything about how the game looks.

**What it unlocks.** Your friends can't get a build until a place for their reports exists, a page for their download exists, and you have said yes in the project's own files. Each part below names the checks it closes (gate rows G8, G9, G14, G15, G16 and exit rows X-07, X-18, X-30, X-31). The order is the order to do them in.

| Part | What | Minutes | Needs |
| --- | --- | --- | --- |
| 1 | The private Discord server | 12 | Discord |
| 2 | Ask three friends, keep a list | 5 | Your phone or chat |
| 3 | The itch.io account and two private pages | 10 | A browser |
| 4 | Read the note your friends get | 5 | The note, below |
| 5 | Say yes to the Executive Producer | 3 | The chat |
| 6 | The two-pad checklist with Orb 2 | 12 | Orb 2, two pads, one PC |

You can stop after any part. Parts 1 to 5 are alone; only part 6 needs Orb 2.

## 1. The private Discord server (12 minutes)

Closes G15 (the report place is set up privately) and half of G9 (the line the package needs).

1. In Discord, press the **+** at the bottom of the server list, then **Create My Own**, then **For me and my friends**. Name it **Orb Combat EX testers (working title)**. Leave the icon as it is: no character art.
2. Your own account: set your display name to something with no real name, no real photo, and turn on **two-step sign-in** (User Settings, then My Account).
3. Open the server's name at the top, then **Server Settings**. Don't turn on **Community**. Under **Widget**, leave it off.
4. **Roles**, then **@everyone**: turn off **Create Invite**, **Mention @everyone**, **Create Threads** and every **Manage** switch. Save.
5. **Channels**: delete every channel except one (a text channel is fine). Delete any voice channel. Your friends can read it, post and attach files.
6. Add no bots, no webhooks and no apps.
7. **Safety Setup**: set the verification level to require a **verified email**.
8. **Invites**: make one invite per friend later (part 2), each set to **1 use** and a short expiry. Don't paste a link anywhere public.
9. Pin this as the channel's first message, as one post: *Adults only. This is private: don't share, screenshot or forward anything from here or from the game. Don't post real names or other personal details, yours or anyone else's. Glance at a file before you attach it.*
10. In your game folder, open `.private\testers\` and make a text file called `report-channel.txt` with one line in plain words, for example: `the private test channel you were invited to with your key`. No link, no handle, no name. The friends' package can't be built without this line.

Legal's full ten steps are in `docs/legal/report-server-settings.md` if anything above is unclear.

## 2. Ask three friends, keep a list (5 minutes)

Closes G16 once they reply later.

1. Message the two friends with a Steam Deck and one more as a spare. Say: it is a private test of a rough fighting game, a first session takes 60 to 90 minutes, they must be 18 or older, and they need a free itch.io account (a name with nothing personal in it is fine).
2. Don't send any invite yet. The invites go out with the keys.
3. Keep a list of who said yes in a file **outside the project** (on your PC, not in the game folder). In `.private\testers\names.txt` put their Discord and itch.io names, one per line, so the project's check can warn you if a name ever slips into a file.
4. Tell the Executive Producer **only how many said yes**. Their names never go in a message to the team.
5. Later, each friend writes in the channel: *I have read the note and the README, I am an adult.* A second player in the same home writes the same with "Second player:" in front. Tick them off your list.

Two more friends who don't see the game until the end are a later ask; note it, don't send it yet.

## 3. The itch.io account and two private pages (10 minutes)

Closes the account half of G14 and starts X-30 and X-31 (the practice upload, then the real one).

1. Go to itch.io and register an account. The name must have no personal detail.
2. **Dashboard**, then **Create new project**. Fill in only these: **Title** `Orb Combat EX (working title)`; **Kind of project** Downloadable; **Pricing** No payments (free, no tip jar, no pay-what-you-want); no cover image, or a plain text one.
3. Go to the **Visibility & access** part at the bottom of the edit page and choose **Restricted**. Save. The page must stay out of browse and search.
4. In the edit page's settings, make sure these are off: **comments**, **ratings**, the **community** tab, the **devlog**, anything that shows who downloaded.
5. Open the page's address in a **logged-out** browser window (a private window). It must not open. If it does, set it back to Restricted.
6. Repeat steps 2 to 5 for a **second, practice page** called `Private fighting-game test build`. It is for the dummy upload and roll-back rehearsal, so nothing real goes wrong on the real page.
7. Don't write the page words yourself. The Executive Producer hands you the page text (Legal's fixed lines) after Legal has read it. Don't create keys or send any until Legal has read the finished page.
8. Install itch.io's upload tool, **butler**, from its own docs page (itch.io/docs/butler). When it asks you to log in, do that in its own window. **Never paste your itch.io key into a file, a chat or a message.**
9. In the game folder, make `.private\store\itch-target.txt` with one line, `youraccountname/pagename`, for the real page. Make a second file for the practice page when Tools asks. These files stay on your PC.

## 4. Read the note your friends get (5 minutes)

Closes G9 and G14 (the paperwork read item by item).

1. Open `homework\1 Urgent\2 Read - what your friends are told (5 min).md`. It is the note word for word.
2. Wherever it has a note in square brackets asking you something, answer **yes or no** in the chat to the Executive Producer.
3. One of them is the deletion promise: *If you ask, Orb will delete your report files and messages from the report server, and Orb's own copies, within 14 days. Discord and the AI tools may keep copies under their own rules, and Orb cannot remove what someone else has already saved.* Legal recommends yes. If you say no, that sentence comes out before anyone gets the note.
4. The note's first paragraph is Legal's fixed safety wording. Legal owns it: read it, you are not asked to rule on it.

## 5. Say yes to the Executive Producer (3 minutes)

Closes G8 (your recorded yes). The Executive Producer writes the two approval files in the project from what you say in the chat; you don't edit any file.

1. Say, in your own words in the chat, either or both of these, once the Executive Producer asks (it asks when the checks are green; if it has not asked yet, skip this part):
   - *Yes to desktop test builds for named adult outside testers, through a private download page only.*
   - *Yes to the private, key-only itch.io page, for named friends only, free and unpromoted.*
2. Each yes is good for 30 days; then you are asked again.

## 6. The two-pad checklist with Orb 2 (12 minutes)

Closes X-07 (the two-pad run, signed). Also the first rehearsal for X-18 (a first match from the guide alone) if you follow only the guide's words.

1. Orb 2 beside you, one PC, two controllers. The Executive Producer gives you the build to open and says whether the beam row (row 9) is used on it.
2. Open `docs/controls/two-pad-checklist.md` and work down the rows, tick **Pass** or **Fail**. For a fail, write what you saw in a few words. It takes under 15 minutes.
3. At the bottom write **Pass** or **Fail** and both your names, and send the page, or a photo of it, to the Executive Producer in the chat.

## What this sitting does not cover

- **A Steam Deck first look** (X-24, X-26): it needs a Deck in your hands. There is a separate homework page.
- **Linux first start** (G23): one friend with a Linux machine starts the program once, after the package exists.
- **A friend's sheet coming back** (X-18, X-19): needs the package and a friend.
- **The real upload and roll-back** (X-30, X-31): needs the package; Tools gives you the exact command and watches with you.
- **A licence choice**: not part of this sitting.
