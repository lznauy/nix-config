# Shared provider facts; each client keeps its own protocol adapter.
{
  deepseek = {
    name = "DeepSeek";
    baseURL = "https://api.deepseek.com/v1";
    anthropicURL = "https://api.deepseek.com/anthropic";
    origin = "https://api.deepseek.com";
    secret = "api_keys/deepseek";
    model = "deepseek-v4-pro";
    fastModel = "deepseek-v4-flash";
    claudeModel = "deepseek-v4-pro[1m]";
    context = 256000;
    output = 4096;
    input = [ "text" ];
  };
}
