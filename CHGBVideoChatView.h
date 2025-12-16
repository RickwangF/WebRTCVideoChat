//
//  CHGBVideoChatView.h

#import <UIKit/UIKit.h>
#import <WebRTC/WebRTC.h>
#import "CHGBVideoChatTool.h"

NS_ASSUME_NONNULL_BEGIN

/**
 * 音视频通话的视图，展示音视频通话的所有UI，通过UI控制音视频通话的功能
 */
@interface CHGBVideoChatView : UIView<CHGBVideoChatToolDelegate>

/// 初始化方法
/// @param sourceID 音视频通话的发起方IMUID
/// @param targetID 音视频通话的接听方IMUID
/// @param chatType 音视频通话的类型 0:视频通话 1:音频通话
+ (void)startVideoChatWithSourceID:(NSString *)sourceID
                          TargetID:(NSString *)targetID
                          chatType:(WebRTCChatType)chatType;

@end

NS_ASSUME_NONNULL_END
