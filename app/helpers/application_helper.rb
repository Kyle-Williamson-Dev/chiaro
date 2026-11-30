module ApplicationHelper

  def nav_link(label, path)
    link_to label, path, "aria-current": (request.path.start_with?(path) ? "page" : nil)
  end

end
