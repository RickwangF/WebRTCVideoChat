//
//  NSDictionary+VideoChat.m
//

#import "NSDictionary+VideoChat.h"

@implementation NSDictionary (VideoChat)

/// 如果字典是视频/语音通话消息则使用此方法获取会话列表显示消息
- (NSString *)videoChatDisplayText {
    NSString *text = self[@"type"];
    if (text && [text isKindOfClass:NSString.class]) {
        return [text isEqualToString:@"1"] ? @"[视频通话]":@"[语音通话]";
    }
    
    NSNumber *value = self[@"type"];
    if (value && [value isKindOfClass:NSNumber.class]) {
        return [value isEqualToNumber:@1] ? @"[视频通话]":@"[语音通话]";
    }
    return @"";
}

@end
