//
//  CHGBVideoChatMsgTool.h
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 保存和读取音视频通话未读消息的工具类
@interface CHGBVideoChatMsgTool : NSObject

/// 设置下次音频通话消息不保存
/// @param nextTimeWontAdd 下次不保存的标志
+ (void)setNextTimeWontAdd:(BOOL)nextTimeWontAdd;

/// 保存未读的音视频通话消息
/// @param msgId 消息的本地ID
+ (void)saveUnreadVideoChatMsg:(NSString *)msgId;

/// 查看消息ID是否在未读音视频通话消息中
/// @param msgId 消息的本地ID
+ (BOOL)containsUnreadVideoChatMsg:(NSString *)msgId;

/// 将消息的ID加入到需要移除的未读音视频通话消息数组中
/// @param msgId 消息的本地ID
+ (void)addVideoChatMsgToNeedRemoveArray:(NSString *)msgId;

/// 清除需要移除的未读音视频通话消息数组
+ (void)clearNeedRemoveArray;

/// 移除未读的音视频通话消息
/// @param msgId 消息的本地ID
+ (void)removeUnreadVideoChatMsg:(NSString *)msgId;

@end

NS_ASSUME_NONNULL_END
