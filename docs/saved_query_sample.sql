INSERT INTO saved_queries (name, source, conditions, slack_webhook)
VALUES (
  '渋谷1LDK Slack通知',
  'suumo',
  '{"all":[{"field":"rent_total_yen","op":"<=","value":180000},{"field":"layout","op":"contains","value":"1LDK"}]}',
  'https://hooks.slack.com/services/XXX/YYY/ZZZ'
);
