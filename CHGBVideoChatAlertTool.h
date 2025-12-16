//
//  CHGBVideoChatAlertTool.h

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 视频通话声音提示工具类
@interface CHGBVideoChatAlertTool : NSObject

/// 视频通话邀请时，扬声器循环播放视频通话邀请的声音
+ (void)startLoopPlayVideoChatAlert;

/// 音频通话邀请时，听筒循环播放音频通话邀请的声音
+ (void)startLoopPlayVideoChatEarPhone;

/// 接听视频通话和音频通话时，开始循环震动
+ (void)startLoopShake;

/// 停止播放声音和震动
+ (void)stopPlay;

@end

NS_ASSUME_NONNULL_END
