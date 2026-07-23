module AiWidget
  class MessagesController < ActionController::Base
    def create
      message = params[:message].to_s.strip
      return render_error("message is required", status: :bad_request) if message.empty?

      identity = AiWidget.configuration.resolve_identity(request)
      tenant_key = AiWidget.configuration.resolve_tenant(request)

      intent = AiWidget::IntentResolver.new.resolve(
        prompt: message,
        context: {
          tenant_key: tenant_key,
          available_actions: AiWidget.configuration.registered_action_names
        }
      )

      handle_intent(intent: intent, identity: identity, tenant_key: tenant_key)
    rescue StandardError => e
      Rails.logger.error("[AiWidget] failed to handle chat message: #{e.class}: #{e.message}")
      render_error("Something went wrong handling your request.", status: :internal_server_error)
    end

    private

    # Runs the resolved intent and writes an AiWidget::AuditLog row for the
    # attempt no matter what happens - unregistered action, successful
    # handler, or a handler that raises. The audit write happens before the
    # exception propagates, so it survives even a handler crash.
    def handle_intent(intent:, identity:, tenant_key:)
      action_name = intent[:action]
      action_params = intent[:params]
      identity_key = identity_key_for(identity)

      unless AiWidget.configuration.registered_action?(action_name)
        write_audit_log(
          tenant_key: tenant_key, identity_key: identity_key, action_name: action_name,
          params: action_params, result: { "error" => "action not registered" }
        )
        return render_error("I can't help with that yet.", status: 422)
      end

      begin
        result = AiWidget.configuration.run_action(action_name, action_params, identity)
      rescue StandardError => e
        write_audit_log(
          tenant_key: tenant_key, identity_key: identity_key, action_name: action_name,
          params: action_params, result: { "error" => "#{e.class}: #{e.message}" }
        )
        raise
      end

      write_audit_log(
        tenant_key: tenant_key, identity_key: identity_key, action_name: action_name,
        params: action_params, result: result
      )
      render json: { action: action_name, result: result }
    end

    # Identity is an opaque object/hash from the host's identity_resolver -
    # this just needs a stable string for the audit trail.
    def identity_key_for(identity)
      case identity
      when String then identity
      when Hash then (identity[:id] || identity["id"] || identity).to_s
      else
        identity.respond_to?(:id) ? identity.id.to_s : identity.to_s
      end
    end

    # A failure writing the audit log itself is logged, not raised - it must
    # never mask the real result/error of the action it was recording.
    def write_audit_log(tenant_key:, identity_key:, action_name:, params:, result:)
      AiWidget::AuditLog.create!(
        tenant_key: tenant_key,
        identity_key: identity_key,
        action_name: action_name.to_s,
        params: params,
        result: result
      )
    rescue StandardError => e
      Rails.logger.error("[AiWidget] failed to write audit log: #{e.class}: #{e.message}")
    end

    def render_error(message, status:)
      render json: { error: message }, status: status
    end
  end
end
