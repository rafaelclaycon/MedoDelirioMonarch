<div align="center">
  <img width="114" height="114" src="docs/icon.png" alt="Medo e Delírio em Brasília handwritten over a yellow diamond on a green background.">
  <h1>Medo e Delírio Monarch</h1>
  <p>
    What if the <a href="https://github.com/rafaelclaycon/MedoDelirioBrasilia">Medo e Delírio app</a> had been made in <b>2015</b>, for <b>iOS 9</b>?
  </p>
  <p>
    <img src="https://img.shields.io/badge/iOS-9.0-0d993d?style=flat-square&logo=apple&logoColor=white" alt="iOS 9.0">
    <img src="https://img.shields.io/badge/Xcode-7.3.1-1d8cf0?style=flat-square&logo=xcode&logoColor=white" alt="Xcode 7.3.1">
    <img src="https://img.shields.io/badge/OS_X-10.11_El_Capitan-5b6b8c?style=flat-square" alt="OS X 10.11 El Capitan">
    <img src="https://img.shields.io/badge/Swift-2.2-f05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 2.2">
  </p>
</div>

<p align="center">
  <img width="820" src="docs/screens.png" alt="Three screens of the app: the list of vírgulas, the list of episodes with a mini player above the tabs, and the full player with the podcast's cover.">
</p>

[Medo e Delírio em Brasília](https://podcasts.apple.com/br/podcast/medo-e-del%C3%ADrio-em-bras%C3%ADlia/id1502134265) is a Brazilian political podcast known for its *vírgulas*, the sound bites it drops in between the narration. The [real app](https://apps.apple.com/br/app/medo-e-del%C3%ADrio/id1625199878) is written in SwiftUI for today's iPhones.

This one is an experiment: the same idea, rebuilt with only the tools and APIs a developer had in the days of the iPhone 6s, 3D Touch and Swift changing its syntax every year.

## Why Monarch?

Inside Apple, versions of iOS go by secret names, and for years those names came from **ski resorts**. iOS 7 was Innsbruck, iOS 8 was Okemo, and [iOS 9.0 was **Monarch**](https://www.imore.com/ios-version-codenames), after a ski area high up in the Colorado Rockies.

iOS 9.0 is the oldest version this app runs on, so the name was right there for the taking. It's also built on a Mac running El Capitan, which makes it mountains all the way down. 🏔️

No butterflies were involved, and definitely no kings.

## What Works

- 📜 **All the vírgulas.** Around 1,450 of them, with the modern app's five sort orders and a search that ignores accents. Not every sound is on the server yet.
- 🎭 **Reactions.** The same themed collections as the modern app, in a grid of photos.
- 📻 **Every episode.** More than 900, back to 2019, streamed from the podcast's own feed.
- ⏯️ **A proper player.** Mini player above the tabs, scrubber, seven speeds, and controls on the lock screen. It remembers where you stopped.
- 📱 **iPhone and iPad.** From the 4s up, standing up or lying down.

## Coding Like It's 2015

| Today | Here |
| --- | --- |
| SwiftUI | Storyboards, `UITableView` and `UICollectionView` |
| `VStack` and `HStack` | `UIStackView`, brand new in iOS 9 |
| `.searchable` | `UISearchController` |
| `@Observable` | `NSNotificationCenter` |
| `async`/`await` | Closures and `dispatch_async` |
| `Codable` | `NSJSONSerialization` and a lot of `as?` |
| `URL`, `Data`, `Date` | `NSURL`, `NSData`, `NSDate` |
| HTTPS everywhere | Plain HTTP for the app's own server, because iOS 9 doesn't know the authority behind its certificate |

Swift 2.2 is close enough to feel familiar and different enough to trip you up. This is how you asked for the sounds of a reaction:

```swift
func getSounds(reaction reaction: Reaction, completion: Result<[Sound]> -> Void)
```

And no, `Result` didn't come with the language yet. You wrote your own.

## Running It

You'll need **OS X 10.11 El Capitan** and **Xcode 7.3.1**, on an Intel Mac of the era or in a virtual machine.

1. Get the code onto the old Mac. The safest way is to clone the repo on a modern Mac and copy the folder over.
2. Open `MedoDelirioMonarch.xcodeproj`.
3. Pick an iPhone or iPad simulator and press **Run**.

It also runs on an emulated iPhone 5 with iOS 10.3.4, thanks to [Light Touch](https://samhenri.gold/lighttouch/). It hasn't met a real iPhone yet, so if you still have one on iOS 9 or 10 in a drawer, I'd love to know how it goes.

It's built on a virtual El Capitan Mac running on Apple silicon, thanks to [Virtual Intel Mac](https://github.com/nfzerox/VirtualIntelMacOnAppleSilicon).

## The Family

- 🕰️ **[Medo e Delírio 3GS](https://github.com/rafaelclaycon/MedoDelirio3GS):** the same experiment, set in 2011. iOS 5, Objective-C and glossy tab bars.
- 📲 **[Medo e Delírio](https://github.com/rafaelclaycon/MedoDelirioBrasilia):** the real thing, for phones from this decade. [Download it on the App Store](https://apps.apple.com/br/app/medo-e-del%C3%ADrio/id1625199878).

<sub>The screens above come from the original Xcode 7.3.1 build, coaxed into running on a modern Mac, so a few details differ from a real iPhone. This is a fan project, not affiliated with Apple.</sub>
