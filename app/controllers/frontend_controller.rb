class FrontendController < ActionController::Base
  def show
    index = Rails.root.join("public/ui/index.html")
    return head :not_found unless index.file?

    render file: index, layout: false, content_type: "text/html"
  end
end
