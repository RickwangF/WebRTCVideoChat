//
//  CHGBVideoChatActionSheetView.h

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CHGBVideoChatActionSheetView : UIView

+ (void)showWithVideoChatBlock:(void(^)(void))videoChatBlock
                voiceChatBlock:(void(^)(void))voiceChatBlock
                   cancelBlock:(void(^)(void))cancelBlock;

@end

NS_ASSUME_NONNULL_END
