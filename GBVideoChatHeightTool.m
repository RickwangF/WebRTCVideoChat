//
//  GBVideoChatHeightTool.m

#import "GBVideoChatHeightTool.h"
@implementation GBVideoChatHeightTool
static GBVideoChatHeightTool *sharedTool = nil;
+ (instancetype)sharedTool{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedTool = [[self alloc] init];
    });
    return sharedTool;
}

- (CGSize)getVideoChatTextHeightWithMessage:(GBServiceMessageModel *)model {
    if (![model.msg_body.extras.content hasContent]) {
        return CGSizeMake(0, 0);
    }
    
    NSString *contentString = model.msg_body.extras.content;
    NSDictionary *contentDic = [contentString mj_JSONObject];
    if (contentDic == nil || contentDic.count == 0) {
        return [model.msg_body.extras.content stringSizeWithFont:kFont(14) maxWidth:kScreenWidth - 180];
    }
    
    contentString = (NSString *)contentDic[@"content"];
    if (model.from_uid == [[CHGBSignatureModel localSignatureModel].uid longLongValue]) {
        if ([contentString isEqualToString:@"已拒绝"]) {
            contentString = @"对方已拒绝";
        }
    } else {
        if ([contentString isEqualToString:@"已取消"]) {
            contentString = @"对方已取消";
        } else if ([contentString isEqualToString:@"对方忙线中"]) {
            contentString = @"忙线未接听";
        } else if ([contentString isEqualToString:@"连接失败"]) {
            contentString = @"连接失败";
        } else if ([contentString isEqualToString:@"对方无应答"]) {
            contentString = @"对方已取消";
        }
    }
    
    CGSize size = [contentString stringSizeWithFont:kFont(14) maxWidth:kScreenWidth - 180];
    return size;
}

- (CGFloat)getVideoChatLineHeightWithMessage:(IMessage *)msg {
    GBServiceMessageModel *messageModel = [[GBServiceMessageModel alloc] init];
    if (msg.rawContent) {
        NSData *jsonData = [msg.rawContent dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *dic = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableLeaves error:nil];
        messageModel = [GBServiceMessageModel mj_objectWithKeyValues:dic];
    }
    
    if (msg.sender != [[CHGBSignatureModel localSignatureModel].uid longLongValue]) { //自己发送的
        return [self getVideoChatTextHeightWithMessage:messageModel].height < 20 ? 50 : [self getVideoChatTextHeightWithMessage:messageModel].height + 40;
    } else {
        return [self getVideoChatTextHeightWithMessage:messageModel].height < 20 ? 50 : [self getVideoChatTextHeightWithMessage:messageModel].height + 30;
    }
}

@end
