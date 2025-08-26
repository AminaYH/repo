<% @documentation_pages.each_with_index do |page, index| %>

### <%= index + 1 %>. <%= link_to page.title, documentation_path(page.slug) %>

<% page.child_pages.each_with_index do |child_page, child_index| %>

#### <%= index + 1 %>.<%=child_index+1 %>. <%= link_to child_page.title, documentation_path(child_page.slug) %>

## <% end %>

<% end %>
