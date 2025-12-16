//
//  GBVideoChatHeightTool.h

#import <Foundation/Foundation.h>
#import "GBServiceMessageModel.h"
@import Gobelieve;

NS_ASSUME_NONNULL_BEGIN

@interface GBVideoChatHeightTool : NSObject
+ (instancetype)sharedTool;
- (CGSize)getVideoChatTextHeightWithMessage:(GBServiceMessageModel *)model;
- (CGFloat)getVideoChatLineHeightWithMessage:(IMessage *)msg;
@end

NS_ASSUME_NONNULL_END
