//
//  CHGBVideoChatAlertView.h

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CHGBVideoChatAlertView : UIView

+ (void)showWithComfirmBlock:(void(^)(void))confirmBlock
                 CancelBlock:(void(^)(void))cancelBlock;

@end

NS_ASSUME_NONNULL_END
