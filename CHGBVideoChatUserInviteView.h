//
//  CHGBVideoChatUserInviteView.h

#import <UIKit/UIKit.h>
#import "CHGBVideoChatTool.h"
@import Gobelieve;

NS_ASSUME_NONNULL_BEGIN

@interface CHGBVideoChatUserInviteView : UIView

- (instancetype)initWithIsSource:(BOOL)isSource Type:(WebRTCChatType)chatType;

- (void)startShowWaiting;

- (void)stopShowWaiting;

- (void)setChatType:(WebRTCChatType)chatType;

- (void)setChatDescWith:(NSString *)desc;

- (void)hideChatDesc;

- (void)setConversation:(Conversation *)conversation;

@end

NS_ASSUME_NONNULL_END
