#import <AVFoundation/AVAudioSession.h>
#import <UIKit/UIKit.h>

/*
 * LCForcePlayback
 * 让 LiveContainer 里的游戏无视静音键：
 * 把 App 的音频会话类别强制设为 AVAudioSessionCategoryPlayback。
 *
 * 策略：
 * 1) Hook AVAudioSession 所有 setCategory 变体，把类别强行换成 Playback
 *    —— 覆盖游戏引擎（Unity / Cocos / 自研）主动设置类别的情况。
 * 2) 在 App 启动和回到前台时主动设置一次 Playback
 *    —— 覆盖游戏完全不设置类别、直接用系统默认会话的情况。
 */

static id lcLaunchObserver = nil;
static id lcActiveObserver = nil;

static void LCForcePlaybackCategory(void) {
    AVAudioSession *session = [AVAudioSession sharedInstance];
    NSError *error = nil;

    BOOL ok = [session setCategory:AVAudioSessionCategoryPlayback
                              mode:AVAudioSessionModeDefault
                           options:0
                             error:&error];
    if (!ok) {
        [session setCategory:AVAudioSessionCategoryPlayback error:nil];
    }
    [session setActive:YES error:nil];
}

%hook AVAudioSession

- (BOOL)setCategory:(AVAudioSessionCategory)category error:(NSError **)outError {
    return %orig(AVAudioSessionCategoryPlayback, outError);
}

- (BOOL)setCategory:(AVAudioSessionCategory)category
        withOptions:(AVAudioSessionCategoryOptions)options
              error:(NSError **)outError {
    return %orig(AVAudioSessionCategoryPlayback, options, outError);
}

- (BOOL)setCategory:(AVAudioSessionCategory)category
               mode:(AVAudioSessionMode)mode
            options:(AVAudioSessionCategoryOptions)options
              error:(NSError **)outError {
    return %orig(AVAudioSessionCategoryPlayback, AVAudioSessionModeDefault, options, outError);
}

- (BOOL)setCategory:(AVAudioSessionCategory)category
               mode:(AVAudioSessionMode)mode
  routeSharingPolicy:(AVAudioSessionRouteSharingPolicy)routeSharingPolicy
            options:(AVAudioSessionCategoryOptions)options
              error:(NSError **)outError {
    return %orig(AVAudioSessionCategoryPlayback, AVAudioSessionModeDefault, routeSharingPolicy, options, outError);
}

%end

%ctor {
    %init;

    LCForcePlaybackCategory();

    lcLaunchObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:UIApplicationDidFinishLaunchingNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *note) {
                    LCForcePlaybackCategory();
                }];

    lcActiveObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:UIApplicationDidBecomeActiveNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *note) {
                    LCForcePlaybackCategory();
                }];
}
