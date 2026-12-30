# Other providers (OpenRouter, a local server) do not serve OpenAI's model names,
# so the configured model replaces the per-feature defaults there.
module Captain::CustomEndpointModel
  private

  def custom_endpoint_model
    return @custom_endpoint_model if defined?(@custom_endpoint_model)

    model = InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_MODEL')&.value.presence
    @custom_endpoint_model = (model unless Llm::FeatureRouter.standard_openai_endpoint?)
  end

  # The configured model is not in the bundled model registry.
  def model_lookup_options
    return {} unless custom_endpoint_model

    { provider: :openai, assume_model_exists: true }
  end
end
