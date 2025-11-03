import boto3, os, json

def lambda_handler(event, context):
    print("Event:", json.dumps(event))
    print("Environment variables:", json.dumps(dict(os.environ)))
    sns = boto3.client('sns')
    topic_arn = os.environ.get('SNS_TOPIC_ARN', 'NOT_FOUND')
    print(f"Using topic ARN: {topic_arn}")
    message = "Hey! This is your daily reminder "
    response = sns.publish(TopicArn=topic_arn, Message=message)
    print("SNS response:", response)
    return {'status': 'message sent'}
