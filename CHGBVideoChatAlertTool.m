//
//  CHGBVideoChatAlertTool.m

#import "CHGBVideoChatAlertTool.h"
#import "CHGBVideoChatTool.h"

@interface CHGBVideoChatAlertTool ()

/// 听筒循环播放的定时器名称
@property (nonatomic, copy, class, readonly) NSString *earphoneTimerName;

/// 扬声器循环播放的定时器名称
@property (nonatomic, copy, class, readonly) NSString *playTimerName;

/// 震动的定时器名称
@property (nonatomic, copy, class, readonly) NSString *shakeTimerName;

/// 扬声器循环播放的次数
@property (nonatomic, assign, class) NSInteger count;

/// 扬声器循环播放的总次数
@property (nonatomic, assign, class) NSInteger playTime;

/// 听筒循环播放的次数
@property (nonatomic, assign, class) NSInteger earphoneCount;

/// 听筒循环播放的总次数
@property (nonatomic, assign, class) NSInteger earphoneTime;

/// 循环震动的总次数
@property (nonatomic, assign, class) NSInteger shakeTime;

/// 循环震动的次数
@property (nonatomic, assign, class) NSInteger shakeCount;

@end

static NSInteger _count = 1;
static NSInteger _playTime = 20;
static NSInteger _inviteCount = 1;
static NSInteger _inviteTime = 20;
static NSInteger _shakeTime = 20;
static NSInteger _shakeCount = 1;

@implementation CHGBVideoChatAlertTool

@dynamic playTimerName, count, playTime;

+ (NSString *)playTimerName {
    return [@"playTimer" copy];
}

+ (NSInteger)count {
    return _count;
}

+ (void)setCount:(NSInteger)count {
    _count = count;
}

+ (NSInteger)playTime {
    return _playTime;
}

+ (void)setPlayTime:(NSInteger)playTime {
    _playTime = playTime;
}

+ (NSString *)earphoneTimerName {
    return [@"earphoneTimer" copy];
}

+ (NSInteger)earphoneCount {
    return _inviteCount;
}

+ (void)setEarphoneCount:(NSInteger)inviteCount {
    _inviteCount = inviteCount;
}

+ (NSInteger)earphoneTime {
    return _inviteTime;
}

+ (void)setEarphoneTime:(NSInteger)inviteTime {
    _inviteTime = inviteTime;
}

+ (NSString *)shakeTimerName {
    return [@"shakeTimer" copy];
}

+ (NSInteger)shakeTime {
    return _shakeTime;
}

+ (void)setShakeTime:(NSInteger)shakeTime {
    _shakeTime = shakeTime;
}

+ (NSInteger)shakeCount {
    return _shakeCount;
}

+ (void)setShakeCount:(NSInteger)shakeCount {
    _shakeCount = shakeCount;
}

/// 视频通话邀请时，扬声器循环播放视频通话邀请的声音
+ (void)startLoopPlayVideoChatAlert {
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:self.playTimerName interval:3.1 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        _count++;
        if (_count >= _playTime) {
            _count = 1;
            [self stopPlay];
            return;
        }
        [[CHAudioPlayer sharedInstance] playVideoChat];
    }];
}

/// 音频通话邀请时，听筒循环播放音频通话邀请的声音
+ (void)startLoopPlayVideoChatEarPhone {
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:self.earphoneTimerName interval:3.15 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        _inviteCount++;
        if (_inviteCount >= _inviteTime) {
            _inviteCount = 1;
            [self stopPlay];
            return;
        }
        [[CHAudioPlayer sharedInstance] playVideoChatEarPhone];
    }];
}


/// 接听视频通话和音频通话时，开始循环震动
+ (void)startLoopShake {
    [[CHGCDTimerManager sharedInstance] scheduledGCDTimerWithName:self.shakeTimerName interval:3.1 queue:dispatch_get_global_queue(0, 0) repeats:YES action:^{
        _shakeCount++;
        if (_shakeCount >= _shakeTime) {
            _shakeCount = 1;
            [self stopPlay];
            return;
        }
        
        [[CHAudioPlayer sharedInstance] shake];
    }];
}

/// 停止播放声音和震动
+ (void)stopPlay {
    [[CHAudioPlayer sharedInstance] stop];
    _inviteCount = 1;
    _count = 1;
    _shakeCount = 1;
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:self.earphoneTimerName];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:self.playTimerName];
    [[CHGCDTimerManager sharedInstance] cancelTimerWithName:self.shakeTimerName];
    [[CHGBVideoChatTool sharedInstance] configEarPhoneAudioSession];
}

@end
