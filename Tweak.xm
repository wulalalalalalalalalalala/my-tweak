#import <AVFoundation/AVAudioSession.h>
#import <UIKit/UIKit.h>

static id lcLaunchObserver = nil;
static id lcActiveObserver = nil;
static id lcInterruptObserver = nil;
static id lcRouteObserver = nil;
static NSTimer *lcWatchTimer = nil;
static BOOL lcInterrupted = NO;

static void LCSetPlayback(void) {
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback
                    mode:AVAudioSessionModeDefault
                 options:0
                   error:nil];
    [session setActive:YES error:nil];
}

static void LCEnsurePlayback(void) {
    if (lcInterrupted) return;
    AVAudioSession *session = [AVAudioSession sharedInstance];
    BOOL catOK = [[session category] isEqualToString:AVAudioSessionCategoryPlayback];
    BOOL activeOK = [[session valueForKey:@"active"] boolValue];
    if (catOK && activeOK) return;
    if (!catOK) {
        [session setCategory:AVAudioSessionCategoryPlayback
                        mode:AVAudioSessionModeDefault
                     options:0
                       error:nil];
    }
    if (!activeOK) {
        [session setActive:YES error:nil];
    }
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

- (BOOL)setActive:(BOOL)active error:(NSError **)outError {
    if (!active && !lcInterrupted) active = YES;
    return %orig(active, outError);
}

- (BOOL)setActive:(BOOL)active
      withOptions:(AVAudioSessionSetActiveOptions)options
            error:(NSError **)outError {
    if (!active && !lcInterrupted) active = YES;
    return %orig(active, options, outError);
}

%end

%ctor {
    %init;
    LCSetPlayback();

    lcLaunchObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:UIApplicationDidFinishLaunchingNotification
                    object:nil queue:[NSOperationQueue mainQueue]
               usingBlock:^(NSNotification *note) { LCSetPlayback(); }];

    lcActiveObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:UIApplicationDidBecomeActiveNotification
                    object:nil queue:[NSOperationQueue mainQueue]
               usingBlock:^(NSNotification *note) { LCSetPlayback(); }];

    lcInterruptObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:AVAudioSessionInterruptionNotification
                    object:nil queue:[NSOperationQueue mainQueue]
               usingBlock:^(NSNotification *note) {
        NSNumber *typeNum = note.userInfo[AVAudioSessionInterruptionTypeKey];
        AVAudioSessionInterruptionType type = (AVAudioSessionInterruptionType)typeNum.integerValue;
        if (type == AVAudioSessionInterruptionTypeBegan) {
            lcInterrupted = YES;
        } else if (type == AVAudioSessionInterruptionTypeEnded) {
            lcInterrupted = NO;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ LCSetPlayback(); });
        }
    }];

    lcRouteObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:AVAudioSessionRouteChangeNotification
                    object:nil queue:[NSOperationQueue mainQueue]
               usingBlock:^(NSNotification *note) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ LCEnsurePlayback(); });
    }];

    lcWatchTimer = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                   repeats:YES
                                                     block:^(NSTimer *timer) {
        LCEnsurePlayback();
    }];
}
