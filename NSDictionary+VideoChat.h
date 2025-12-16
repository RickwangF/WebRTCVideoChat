//
//  NSDictionary+VideoChat.h
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSDictionary (VideoChat)

/// 如果字典是视频/语音通话消息则使用此方法获取会话列表显示消息
- (NSString *)videoChatDisplayText;

@end

NS_ASSUME_NONNULL_END
