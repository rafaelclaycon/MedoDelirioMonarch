//
//  AppDelegate.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import AVFoundation
import UIKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(application: UIApplication, didFinishLaunchingWithOptions launchOptions: [NSObject: AnyObject]?) -> Bool {
        window?.tintColor = UIColor(red: 0.05, green: 0.6, blue: 0.24, alpha: 1)

        // Vírgulas and episodes play even with the iPhone on silent.
        _ = try? AVAudioSession.sharedInstance().setCategory(AVAudioSessionCategoryPlayback)

        SystemControls.sharedControls.start()
        return true
    }

    func applicationDidEnterBackground(application: UIApplication) {
        EpisodePlayer.sharedPlayer.saveProgress()
    }

    func applicationWillTerminate(application: UIApplication) {
        EpisodePlayer.sharedPlayer.saveProgress()
    }
}
