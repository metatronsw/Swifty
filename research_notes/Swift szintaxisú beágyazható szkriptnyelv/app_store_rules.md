# Apple's rules for an embedded scripting language and bytecode VM (as of 27 December 2026)

**Wording note for the report writer.** The assignment asked for exact rule text. This file restates each clause in its own words, condition by condition, because only one short quotation from fetched pages is allowed. Every clause has a deep link that opens Apple's live wording. Copy exact text from there, not from this file.

"Summary only" marks a page that could not be opened and is known only from a search-result summary. Apple's own pages were read on 27 December 2026.

## 1. App Review Guidelines 2.5.1, 2.5.2 and 4.7: current rules and 2025-2026 changes

### Takeaway
2.5.2 is the controlling rule. Its wording has not changed since at least February 2024, and it has no exception for interpreted code. 4.7 covers only a short list of software kept outside the binary, and 4.7.2 stops the host from giving that software native APIs without Apple's permission.

### Cited Findings

**Current rules (restated)**
- The guidelines were last updated on 16 October 2026 — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 2.5.1: use public APIs only, run on the current OS release, drop deprecated technology, use each framework for its intended purpose, and mention that use in the app description — [2.5.1](https://developer.apple.com/app-store/review/guidelines/#2.5.1)
- 2.5.2, main rule: the app must be complete in its bundle and stay inside its own container. It may not download, install or run code that adds or alters features, in itself or in other apps — [2.5.2](https://developer.apple.com/app-store/review/guidelines/#2.5.2)
- 2.5.2, only exception: apps that teach coding or let students test code may download code in limited cases. The code must serve no other purpose, and the user must be able to see and edit all source the app supplies — [2.5.2](https://developer.apple.com/app-store/review/guidelines/#2.5.2)
- 4.7 allows these kinds of software outside the binary: HTML5 and JavaScript mini apps and mini games, streaming games, chatbots, plug-ins, and downloadable games for console or PC emulators. The host developer answers for all of it — [4.7](https://developer.apple.com/app-store/review/guidelines/#third-party-software)
- 4.7.1: hosted software must meet the privacy rules, offer filtering, reporting and blocking, and follow the payment rules in 3.1 — [4.7.1](https://developer.apple.com/app-store/review/guidelines/#4.7.1)
- 4.7.2: the host may not open native platform APIs or technologies to hosted software unless Apple agreed beforehand — [4.7.2](https://developer.apple.com/app-store/review/guidelines/#4.7.2)
- 4.7.3: each hosted item needs its own explicit user consent before it gets user data or a privacy permission — [4.7.3](https://developer.apple.com/app-store/review/guidelines/#4.7.3)
- 4.7.4: the host must supply an index of all hosted software with metadata and universal links — [4.7.4](https://developer.apple.com/app-store/review/guidelines/#4.7.4)
- 4.7.5: items rated above the host app must be identifiable and gated by verified or declared age — [4.7.5](https://developer.apple.com/app-store/review/guidelines/#4.7.5)

**Related rules that also matter**
- Apple defines mini apps as software, scripts or game content added after installation, written in "HTML5 or JavaScript, or another language approved by Apple", and subject to agreement clause 3.3.1(B) — [Mini Apps Partner Program, Q&A](https://developer.apple.com/programs/mini-apps-partner/)
- 2.4.5(iv), Mac App Store only: an app may not download additional code or resources that add functionality or significantly change what was reviewed — [2.4.5](https://developer.apple.com/app-store/review/guidelines/#2.4.5)
- 2.5.19 (new, October 2026): no hidden, dormant or undocumented features. Hiding them by obfuscation can cost the app and the developer account — [2.5.19](https://developer.apple.com/app-store/review/guidelines/#2.5.19)
- 2.3.1(a): new features must be described specifically in the Notes for Review and be reachable by the reviewer — [2.3.1](https://developer.apple.com/app-store/review/guidelines/#2.3.1)

**What changed in 2025-2026**

| Date | Change | Touches code rules? | Source |
|---|---|---|---|
| 1 May 2025 | US external-link rules (3.1.x) | No | [Apple](https://developer.apple.com/news/?id=9txfddzf) |
| 9 Jun 2025 | Subscriptions, finance apps | No | [Apple](https://developer.apple.com/news/?id=r9dcmrvs) |
| 13 Nov 2025 | 4.7 names JavaScript next to HTML5; 4.7.2 adds platform technologies to the ban on exposing APIs; 4.7.5 becomes an age gate | **Yes** | [Apple](https://developer.apple.com/news/?id=ey6d8onl) |
| 6 Feb 2026 | Anonymous chat under 1.2 | No | [Apple](https://developer.apple.com/news/?id=d75yllv4) |
| 8 Jun 2026 | 1.2, 4.3, 4.5.3 | No | [Apple](https://developer.apple.com/news/?id=a233fmpw) |
| 16 Oct 2026 | New 2.5.19, new 2.3.14, 1.2, 3.1.1(a), 5 | **Yes (2.5.19)** | [Apple](https://developer.apple.com/news/?id=92th7e5i) |

- Apple presents 2.5.19 as aimed at apps that misrepresent themselves in review and then change after approval — [Apple, 16 Oct 2026](https://developer.apple.com/news/?id=vvzx6cul)
- 2.5.2 is word-for-word identical in archived copies from [3 Feb 2024](http://web.archive.org/web/20240203100703/https://developer.apple.com/app-store/review/guidelines/), [3 Mar 2025](http://web.archive.org/web/20250303094622/https://developer.apple.com/app-store/review/guidelines/), [1 Oct 2025](http://web.archive.org/web/20251001205620/https://developer.apple.com/app-store/review/guidelines/), [2 Mar 2026](http://web.archive.org/web/20260302004026/https://developer.apple.com/app-store/review/guidelines/) and [1 Aug 2026](http://web.archive.org/web/20260801145205/https://developer.apple.com/app-store/review/guidelines/), and today. 2.5.1 is identical in the last three and today.
- Apple's page marks 2.5.1, 2.5.2, 2.5.19 and 4.7 as also applying to notarization review, which covers alternative distribution. 2.4.5 is not marked — [guidelines page](https://developer.apple.com/app-store/review/guidelines/), [its filter script](https://developer.apple.com/app-store/review/guidelines/scripts/filterNotarized.js)

### Inferences
- The guideline and the agreement do not match. The agreement tolerates downloaded interpreted code under conditions (section 2). 2.5.2 bans downloaded code that changes features and does not mention interpretation. Apple cited both in March 2026, so an app has to satisfy both.
- A home-made language is not on the 4.7 list. A catalogue of downloadable third-party scripts would need Apple's approval of the language, and again for exposing native APIs.
- 4.7.2 collides with the plan to call Foundation directly from scripts, but only for downloaded third-party scripts. Scripts in the bundle or typed by the user are not software offered under 4.7.

### Gaps
- Whether a custom-language script can count as a 4.7 plug-in is not stated anywhere Apple publishes.
- Apple describes no public process for getting a language approved.

## 2. License agreement clause on interpreted code

### Takeaway
The clause is now Section 3.3.1(B), Executable Code. Downloading executable code is banned, while interpreted code may be downloaded if three conditions all hold. The clause was last rewritten on 8 October 2025, and the change loosened it slightly.

### Cited Findings
- 3.3.1(B), first paragraph: executable code may not be downloaded or installed. Interpreted code may be downloaded only if it (a) does not give the app a different primary purpose from the one intended and advertised, (b) does not get around signing, the sandbox or other OS security, and (c) for App Store apps, does not create a store for other apps — [3.3.1(B)](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331)
- 3.3.1(B), second paragraph, for learn-to-program apps: they may download and run executable code if (i) it fills at most 80 percent of the screen, (ii) a visible sign shows this is a programming environment, (iii) there is no store for other code or apps, and (iv) all supplied source is viewable and editable. Precompiled libraries are given as an example of what is not allowed — [3.3.1(B)](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331)
- Changed on 8 October 2025: Apple's log lists updated requirements for interpreted code in 3.3.1(B) — [Apple](https://developer.apple.com/news/?id=fnkpd51y)
- Comparison of the [5 Sep 2025 copy](http://web.archive.org/web/20250905214558/https://developer.apple.com/support/terms/apple-developer-program-license-agreement/) with the [2 Nov 2025 copy](http://web.archive.org/web/20251102054003/https://developer.apple.com/support/terms/apple-developer-program-license-agreement/):
  - The purpose test no longer refers to the app as submitted to the App Store.
  - The store ban used to cover other code as well as other apps. It now covers only other apps, and only for App Store distribution.
  - The security condition is the same.
- The wording is unchanged in the [2 May 2026 copy](http://web.archive.org/web/20260502113447/https://developer.apple.com/support/terms/apple-developer-program-license-agreement/) and today. The document code went from LYL217 (September 2025) to LYL262 (now).
- The latest announced agreement revision is 13 October 2026. It does not touch 3.3.1(B) — [Apple](https://developer.apple.com/news/?id=17mwd36z)
- The clause was numbered 3.3.2 in 2017 — [CodePush README](https://github.com/microsoft/react-native-code-push#store-guideline-compliance). Apple reorganised Section 3.3 on 22 December 2023 — [Apple](https://developer.apple.com/news/?id=7k36ynqd)
- 3.3.1(A): documented APIs only, no private APIs. Mac App Store apps may use only what ships by default with macOS, Xcode or Swift Playground — [3.3.1(A)](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#a331)
- 3.3.1(C): extra features may not be unlocked outside the App Store channels without Apple's written approval, except through in-app purchase — [agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331)
- 3.3.1(D), Mac App Store: all files needed to run must be in the bundle, and the app may not act as a delivery channel for software such as a plug-in shop — [agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331)
- Attachment 2, 2.4: in-app purchase may not deliver additional executable code. Downloaded purchases must be data only — [agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/)
- 3.2(e) gained new items between May 2026 and today, including a ban on deceiving people about what a program does through harmful changes made after review — [3.2](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#ADPLA3.2)
- The binding text is the English version accepted in the developer's own account — [Agreements and Guidelines](https://developer.apple.com/support/terms/)

### Inferences
- The 3.2(e) change probably came with the 13 October 2026 revision, whose log mentions security requirements in Section 3.2.
- The learn-to-program exception does not fit bytecode-only delivery, because the source must be visible and editable.

### Gaps
- The version inside a developer account was not seen, only Apple's public copy.

## 3. Does private VM bytecode count as interpreted or executable code?

### Takeaway
Apple does not define either term and has published nothing on private bytecode that could be found. Practice favours treating it as interpreted code when an in-app interpreter runs it, but this is tolerated practice, not a written permission.

### Cited Findings
- The full public agreement contains no definition of interpreted code or executable code (text searched) — [agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/)
- Apple's technical documentation treats byte-code as input that a JIT compiler turns into machine instructions, so it separates the two. This is not review policy — [Porting JIT compilers](https://developer.apple.com/documentation/apple-silicon/porting-just-in-time-compilers-to-apple-silicon)
- **React Native Hermes / Expo:** with EAS Update, clients on iOS download Hermes bytecode files, or binary diffs of them, over the air (25 February 2026) — [Expo SDK 55](https://expo.dev/changelog/sdk-55)
- Expo tells developers that updates must follow store rules and that behaviour changes usually need review — [Expo Update docs](https://docs.expo.dev/eas-update/introduction/)
- **CodePush** relied on the interpreted-code clause for JavaScript updates that stay close to the approved purpose — [README](https://github.com/microsoft/react-native-code-push#store-guideline-compliance)
- **Shorebird (Flutter):** on iOS only the changed Dart code runs, in Shorebird's own interpreter. The company cites 3.3.1(B) — [Shorebird FAQ](https://docs.shorebird.dev/code-push/faq/)
- **Roblox:** native code generation works only for server scripts and Android clients. iOS is not listed — [Roblox docs](https://create.roblox.com/docs/luau/native-code-gen)
- A community member, not Roblox staff, says clients receive only compiled bytecode — [Roblox forum](https://devforum.roblox.com/t/questions-about-luau-bytecode/775659)
- Luau's documentation warns that its VM trusts bytecode to come from its own compiler, and advises signing or encrypting it — [Luau sandboxing](https://luau.org/sandbox)
- **Counter-signal, Expo Go:** on 13 May 2026 Expo limited Hermes bytecode in Expo Go to its own update service. Self-hosted updates must be plain JavaScript. Users may load only projects they or their organisation own — [Expo, 13 May 2026](https://expo.dev/changelog/expo-go-loading-changes-may-2026)
- At that time an Expo Go update had been waiting for App Store approval — [Expo, 4 May 2026](https://expo.dev/changelog/expo-go-and-app-store-may-2026)

### Inferences
- The strongest argument for a private VM is that its bytecode is never mapped as executable memory and is only read by an interpreter loop. Machine code, or dylibs, would clearly be executable code.
- Bytecode is harder to inspect than source. Shipping the matching source, or being able to produce it for review, removes the weakest point.
- Expo gave no reason for the bytecode limit. The link to App Review is likely from the timing but unproven.

### Gaps
- No Apple statement, rejection or approval was found that turns on source versus bytecode.

## 4. JIT

### Takeaway
A normal iOS app cannot JIT. Only alternative browser engines can, in the EU and Japan. On macOS the JIT entitlement is open to everyone, though no Apple page says outright that a Mac App Store app may use it. An interpreter-only VM avoids the whole subject.

### Cited Findings

**iOS and iPadOS**
- Apple DTS, November 2026: ordinary third-party iOS apps cannot use JIT. The entitlement must be authorised by a provisioning profile, and only alternative browser engines can get such a profile. The same holds for the platforms derived from iOS — [Apple forum 858626](https://developer.apple.com/forums/thread/858626)
- BrowserEngineKit needs iOS 17.4 or iPadOS 18, and entitlements are granted by region (EU, Japan) — [BrowserEngineKit](https://developer.apple.com/documentation/browserenginekit)
- Within a browser, only the web-content extension may hold the JIT entitlement. A non-browser app that embeds its own engine may not JIT, and App Store Connect refuses non-browser apps that carry browser-engine entitlements — [Creating browser extensions](https://developer.apple.com/documentation/browserenginekit/creating-browser-extensions-in-xcode)
- **In-app JavaScriptCore gets no JIT** on iOS — [React Native docs](https://reactnative.dev/docs/javascript-environment)
- WebKit's source confirms it: on iOS the JIT is enabled only if the process holds `dynamic-codesigning` or `com.apple.developer.cs.allow-jit` — [ExecutableAllocator.cpp](https://github.com/WebKit/WebKit/blob/main/Source/JavaScriptCore/jit/ExecutableAllocator.cpp)
- WebKit's build script gives those entitlements to its own separate web-content process, which is what WKWebView uses — [process-entitlements.sh](https://github.com/WebKit/WebKit/blob/main/Source/WebKit/Scripts/process-entitlements.sh)

**macOS**
- `com.apple.security.cs.allow-jit` permits writable and executable memory through `MAP_JIT`. Apple names a proprietary macro language as a typical use — [entitlement page](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.cs.allow-jit)
- It is needed only when the app adopts the Hardened Runtime, and then allows a single `MAP_JIT` region — [Porting JIT compilers](https://developer.apple.com/documentation/apple-silicon/porting-just-in-time-compilers-to-apple-silicon)
- Apple DTS calls the entitlement unrestricted on macOS — [Apple forum 858626](https://developer.apple.com/forums/thread/858626)
- A developer reports a shipping, sandboxed Mac App Store app with allow-jit (Electron/V8). It began crashing on macOS 26 with Apple silicon. DTS answered without objecting to the entitlement — [Apple forum 821584, April 2026](https://developer.apple.com/forums/thread/821584)

### Inferences
- A Mac App Store app may very probably use allow-jit, but the evidence is indirect.
- The performance plan should assume an interpreter on every Apple platform, with JIT at most a later macOS-only extra.

### Gaps
- Sources disagree on the iOS entitlement name: DTS and BrowserEngineKit pages use `com.apple.security.cs.allow-jit`, WebKit checks `com.apple.developer.cs.allow-jit`. The outcome is the same.
- No Apple document describing `dynamic-codesigning` was found. It appears here only from WebKit's source.

## 5. Precedents, rejections and the 2025-2026 "vibe coding" dispute

### Takeaway
Interpreters for code the user writes, sees and edits are well established. Trouble starts when an app imports code from outside or acts as an app builder. The closest precedent is negative: Bitrig ran Swift in its own interpreter with native framework calls, and Apple found its iPhone app in breach of 2.5.2.

### Cited Findings

**Status in Apple's US store lookup on 27 December 2026** — [lookup query](https://itunes.apple.com/lookup?id=439571171,1085978097,1405459188,1473805438,1436902243,6747835910,982107779,431946152,1614022293,908519492&country=us)

| App | Embedded engine | Last update |
|---|---|---|
| Codea 4.0 | Lua | 17 Dec 2026 |
| Scriptable 1.8.5 | JavaScript with native bridges | 28 Nov 2026 |
| a-Shell 2.4.2 | Python, Lua, WebAssembly and more | 20 Dec 2026 |
| Pythonista 3 (3.4) | Python | 27 Apr 2023 |
| iSH 1.3.2 | Linux shell | 21 May 2023 |
| Roblox | Luau | 16 Dec 2026 |
| Expo Go 58.0.9 | JavaScript (Hermes) | 14 Dec 2026 |
| Replit 2.230.0 | App builder | 21 Dec 2026 |
| Swift Playground 4.7 | Apple's own | 17 Mar 2026 |
| Bitrig | Own Swift interpreter | **Not listed** |

- Codea 4.0 (17 December 2026) lets an AI agent write Lua and run it in a live preview inside the app — [App Store listing](https://apps.apple.com/us/app/codea/id439571171)

**Earlier cases**
- **Codea, December 2011:** Apple objected to importing .codea packages, and sharing was removed — [Codea forum](https://talk.codea.io/t/apple-notified-us-of-violations-re-downloadable-code/2472). After the June 2017 rule change, version 2.3.7 with import and export was approved — [Codea forum](https://talk.codea.io/t/code-sharing-restrictions-relaxed-by-apple/13041)
- **Pythonista, June 2014:** given 48 hours, the developer removed opening files from other apps, or the app would have been pulled — [developer's post](https://omz-software.com/forum/archive/786_if-we-do-not-receive-an-update-within-forty-eight-hours-your-app-pythonista-may-be-removed-from-sale.html)
- **iSH, October-November 2020:** Apple cited 2.5.2 over package downloads and asked for wget and curl to go. The appeal was accepted on 8 November with an apology — [iSH](https://ish.app/blog/app-store-removal)
- **a-Shell, November 2020:** asked to drop curl, pip and wasm. Appeal granted on 17 November — [Michael Tsai](https://mjtsai.com/blog/2020/11/09/ish-and-a-shell-vs-the-app-store/)

**Timeline of the 2025-2026 dispute**

| Date | Event | Source |
|---|---|---|
| 21 Aug 2025 | Bitrig reaches the App Store | [Michael Tsai](https://mjtsai.com/blog/2025/08/18/bitrig-for-ios-early-access/) |
| 4 and 16 Sep 2025 | Bitrig describes its interpreter, its bytecode, and prebuilt wrappers derived from `.swiftinterface` files | [post 1](https://bitrig.com/blog/swift-interpreter), [post 2](https://bitrig.com/blog/interpreter-bytecode) |
| Dec 2025 | Apple starts blocking updates to Anything, per its developers | [9to5Mac](https://9to5mac.com/2026/04/14/developers-behind-vibe-coding-app-anything-detail-next-steps-after-months-long-fight-with-apple/) |
| 18 Mar 2026 | Replit and Vibecode updates reported blocked. Apple says no rule targets vibe coding and cites 2.5.2 and 3.3.1(B) | [MacRumors](https://www.macrumors.com/2026/03/18/apple-blocks-updates-for-vibe-coding-apps/), [9to5Mac](https://9to5mac.com/2026/03/18/apple-pushing-back-on-vibe-coding-iphone-apps-developers-say/) |
| 26 Mar 2026 | Anything removed, although its rejected update had moved previews to a browser | [MacRumors](https://www.macrumors.com/2026/03/30/apple-pulls-vibe-coding-app/) |
| 3 Apr 2026 | Anything restored, then removed again within days. Its founders say Apple objected to it marketing itself as an app maker | [TechCrunch](https://techcrunch.com/2026/04/14/how-vibe-coding-app-anything-is-rebuilding-after-getting-booted-from-the-app-store-twice/) |
| 7 Apr 2026 | Bitrig says Apple found its iPhone app in breach of 2.5.2. It switches to streaming a simulator from a Mac | [Bitrig](https://bitrig.com/blog/meet-bitrig-remote) |
| 15 May 2026 | Replit ships its first update in four months. Terms not disclosed | [9to5Mac](https://9to5mac.com/2026/05/15/iphone-vibe-coding-app-ships-first-update-in-four-months-after-app-store-review-issue/) |
| 3 Sep 2026 | Expo Go is updated in the App Store for SDK 57. On iOS the same login is now required on both sides | [Expo](https://expo.dev/changelog/expo-go-57-login) |

- Bitrig was still listed on 7 May 2026, without an update for over five months — [Daring Fireball](https://daringfireball.net/linked/2026/05/07/prolost-watches-10). On 27 December 2026 it returned no result in ten national stores, and its [product page](https://apps.apple.com/us/app/bitrig/id6747835910) gave a 404.
- Asked in June 2025 about running dynamic Swift scripts on iOS, Apple DTS said it is technically possible, pointed to WebAssembly, and warned that the guidelines restrict downloadable code. DTS does not speak for App Review — [Apple forum 790932](https://developer.apple.com/forums/thread/790932)

### Inferences
- The Swift interpreter itself was probably not what Apple objected to. Bitrig's purpose was to produce and run new apps inside an app, the same trait as Anything, Replit and Vibecode.
- Codea is the useful contrast: a visible, editable programming environment, even with AI-written code, passed review in December 2026.
- A scripting feature inside an app with a clear purpose of its own sits much closer to Codea or Scriptable than to Bitrig.

### Gaps
- Not known: why Bitrig's listing disappeared, what Replit changed, or what Apple asked of Expo.
- The March 2026 remedies for Replit and Vibecode come from anonymous sources and are not confirmed by Apple.

## 6. Dynamic symbol lookup (dlsym, Objective-C runtime)

### Takeaway
Looking up public system APIs at run time is not banned outright. Apple's documented objection is to arbitrary, script-controlled lookup combined with remote code. Private symbols are forbidden however they are reached.

### Cited Findings
- **March 2017 notice:** Apple warned apps whose code passes arbitrary parameters to `dlopen`, `dlsym`, `respondsToSelector:`, `performSelector:` or `method_exchangeImplementations` and runs remote scripts to change behaviour or reach private APIs. It cited 2.5.2 and 3.3.2, applied even if the ability was unused, and asked for the code to be removed — [text reposted by a developer, Apple forum 73640](https://developer.apple.com/forums/thread/73640)
- An Apple DTS engineer said he knew of no blanket ban on `dlopen` and related calls, and that only App Review can decide (summary only) — [Apple forum 130502](https://developer.apple.com/forums/thread/130502)
- Private APIs are barred by 2.5.1 and by 3.3.1(A) — [2.5.1](https://developer.apple.com/app-store/review/guidelines/#2.5.1), [3.3.1(A)](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#a331)
- Uploads that reference non-public symbols are rejected automatically with error ITMS-90338 (summary only) — [Apple forum 747265](https://developer.apple.com/forums/thread/747265)
- **Precedent for dynamic bridging:** Pythonista lets user scripts call Objective-C classes at run time through the Objective-C runtime — [objc_util docs](https://omz-software.com/pythonista/docs/ios/objc_util.html)
- **Precedent for static bridging:** Bitrig calls native APIs through prebuilt wrappers generated from Apple's public interface files — [Bitrig](https://bitrig.com/blog/swift-interpreter)

### Inferences
- Bindings generated at build time are the safer design. They are visible to review, cannot reach private symbols, and avoid the 2017 pattern.
- If a dynamic bridge is offered at all, it should accept only names from a fixed list in the app, never strings from a script.

### Gaps
- An open 2025 question about using `dlsym` to reach a private function as a fallback has no Apple reply — [Apple forum 773853](https://developer.apple.com/forums/thread/773853)

## 7. Upload toolchain, Intel Macs and alternatives

### Takeaway
An Intel Mac on macOS 13.7 with Xcode 15.2 cannot build an iOS app that the App Store accepts. By Apple's own table it can still build and upload a Mac app. From April 2027 no Intel Mac can build an iOS app for upload, because Xcode 27 runs only on Apple silicon.

### Cited Findings

**Requirements**

| Target | Built with | Uploaded with |
|---|---|---|
| iOS app and extensions | Xcode 26 or later | Xcode 14 or later |
| **macOS app** | **Xcode 6 or later** | **Xcode 14 or later** |
| tvOS app | Xcode 26 or later | Xcode 14 or later |
| visionOS app | Xcode 26 or later | Xcode 15 or later |

Source: [App Store Connect Help, Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)

- Since 28 April 2026, iOS, iPadOS, tvOS, visionOS and watchOS uploads need Xcode 26 and a version 26 SDK. macOS is not listed. Since 9 September 2026, iOS and iPadOS apps must target iOS 13 or later — [Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/)
- From April 2027, iOS and iPadOS apps need the version 27 SDK and must target iOS 15 or later. Again macOS is not listed — [Submitting](https://developer.apple.com/app-store/submitting/)

**Which Mac runs which Xcode** — [Xcode support table](https://developer.apple.com/support/xcode/)

| Xcode | macOS needed | Intel Mac? |
|---|---|---|
| 15.2 (Swift 5.9) | 13.5 to 14.x | Yes |
| 15.3, 15.4 | 14.x | Yes |
| 26 to 26.3 | 15.6 or later | Yes |
| 26.4 to 26.6 | 26.2 or later | Yes |
| 27 to 27.3 (Swift 6.4) | 26.6 or later | **No** |

- Xcode 27 installs and runs only on Apple silicon — [Xcode 27 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes)
- Apple tells Intel users to stay on Xcode 26 or earlier — [Porting JIT compilers](https://developer.apple.com/documentation/apple-silicon/porting-just-in-time-compilers-to-apple-silicon)
- The 2017 iMacs are on Apple's [macOS 13 list](https://support.apple.com/en-us/102861) but not on its [macOS 14 list](https://support.apple.com/en-us/105113). The 27-inch 2017 model was sold with a 3.5GHz Core i5 — [Apple specifications](https://support.apple.com/en-us/111969)

**Alternatives**
- **Upload only:** Transporter lists macOS 10.15 as its minimum and was updated on 8 September 2026, so an old Mac can upload an app built elsewhere — [Apple lookup](https://itunes.apple.com/lookup?id=1450874784&country=us)
- **Xcode Cloud:** setup needs Xcode 15 or later and a remote Git repository — [setup](https://developer.apple.com/documentation/xcode/setting-up-your-project-to-use-xcode-cloud). The first workflow must be created in Xcode; later ones can be managed in App Store Connect — [workflow reference](https://developer.apple.com/documentation/xcode/xcode-cloud-workflow-reference). Developer Program membership includes 25 compute hours a month — [Xcode Cloud](https://developer.apple.com/xcode-cloud/)
- **GitHub Actions:** `macos-26` carries Xcode 26.0.1 to 26.6, and `xcode-27` carries 27.0 to 27.3 — [runner images](https://github.com/actions/runner-images). A standard macOS runner costs $0.062 per minute — [GitHub pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing)
- **Swift Playground** is also on Apple's list of upload tools — [Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)

### Inferences
- If the machine is a 2017 iMac, which the processor suggests, it cannot officially move past macOS 13 and so cannot run Xcode 26.
- The VM itself can be developed on the old Mac as a Swift package. iOS builds, tests against current SDKs, and uploads need another machine or hosted CI.
- An Apple silicon Mac on macOS 26.6 or later covers both today's rule and the April 2027 rule. Buying an Intel Mac would not.
- 2.5.1 still requires a Mac app to run on the current macOS, which the old Mac cannot test.

### Gaps
- No upload was tried. The Mac-app answer rests on Apple's table alone.
- Apple gives no day in April 2027, and says nothing about a macOS SDK minimum.
- Not checked: whether Xcode 15.2 can open a project saved by Xcode 26 or 27, and whether Swift Playground builds with an accepted SDK.

## 8. Do and don't list

### Takeaway
Safe ground: the VM and scripts ship in the bundle, users write and see their own scripts, everything runs in an interpreter, and native calls go through a fixed list. Risk rises with each step toward remote, third-party or hidden code.

### Cited Findings
- The list below applies the rules and cases already cited in sections 1 to 7. The main ones are [2.5.2](https://developer.apple.com/app-store/review/guidelines/#2.5.2), [4.7.2](https://developer.apple.com/app-store/review/guidelines/#4.7.2), [2.5.19](https://developer.apple.com/app-store/review/guidelines/#2.5.19) and [3.3.1(B)](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331).

### Inferences

| Script source | Risk | Why |
|---|---|---|
| In the bundle, source or bytecode | Low | Reviewed with the app |
| Written or edited by the user | Low | Codea, Scriptable, Pythonista, a-Shell |
| Imported by the user from files | Low to medium | Allowed today, but disputed in 2011, 2014 and 2020 |
| Downloaded by the developer for fixes | Medium | Common practice under 3.3.1(B), yet 2.5.2 is stricter |
| Downloaded to add features | High | 2.5.2, 2.5.19, 3.3.1(C); on the Mac also 2.4.5(iv) |
| Third-party script catalogue | High | 4.7 languages, 4.7.2, store ban |
| Generating and running whole apps inside the app | Very high | Bitrig, Anything |

**Do**
1. Ship the VM and first-party scripts in the bundle, and describe the interpreter in the Notes for Review.
2. Let users see and edit scripts, and keep source next to any bytecode.
3. Keep remote updates to fixes and tuning within the advertised purpose. Send new features through review.
4. Run bytecode only in the interpreter, and sign and verify it before loading.
5. Generate native bindings at build time from public interfaces.
6. Give scripts two trust levels: a full native list for bundled and user-written code, and a minimal one for anything downloaded.
7. Make remote loading a compile-time option, and leave it out of Mac App Store builds.

**Don't**
1. Don't pass script-supplied names to `dlopen`, `dlsym`, `NSClassFromString` or `performSelector:`.
2. Don't offer a catalogue of third-party scripts without Apple's prior agreement.
3. Don't use scripts to switch on features the reviewer has not seen, and don't obfuscate them.
4. Don't present the host app as a tool for building apps on the iPhone.
5. Don't sell downloadable scripts through in-app purchase without checking first. The agreement allows only data, and it does not say which side scripts fall on.
6. Don't plan for JIT on iOS, and don't add browser-engine entitlements.
7. Don't plan iOS releases around an Intel Mac.

### Gaps
- The risk levels are judgements from the cases above, not Apple's classification. Only App Review can decide a specific app.
