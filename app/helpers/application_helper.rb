module ApplicationHelper
  # Picture for a record: the uploaded file if there is one, otherwise the pasted link
  def picture_src(attached, fallback_url = nil)
    if attached.attached?
      return rails_blob_path(attached, { :only_path => true })
    else
      return fallback_url.presence
    end
  end

  # Round avatar: the uploaded picture, or the first letter of the name
  def avatar_for(member, size = nil)
    css = ["avatar", size].compact.join(" ")
    name = member&.display_name || "?"

    if member&.avatar&.attached?
      return image_tag(rails_blob_path(member.avatar, { :only_path => true }), { :class => css, :alt => name })
    else
      return content_tag(:span, name.first.upcase, { :class => css, :title => name })
    end
  end
end
