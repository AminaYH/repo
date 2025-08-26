# frozen_string_literal: true

def check_simple_table_data table_selector, table_data, options = {}
  options.reverse_merge! headers: true

  expect(page).to have_selector(table_selector)
  within table_selector do
    if options[:headers]
      header_map = []
      row_count = table_data.raw.length - 1
      within :css, "thead tr" do
        columns = all("th").map { |column| column.text.downcase.strip }
        expect(columns.size).to be >= table_data.headers.size

        table_data.headers.each_with_index do |header, _index|
          column = columns.index header.downcase.strip
          expect(column).not_to be_nil, "#{column} (#{header.downcase.strip}) could not be found"
          header_map << column
        end
      end
      table_rows = table_data.raw[1...table_data.raw.length]
    else
      header_map = (0...table_data.rows.first.length).to_a
      row_count = table_data.raw.length
      table_rows = table_data.raw
    end

    within :css, "tbody" do
      expect(all("tr").size).to eq row_count

      xpath_base = ".//tr[%i]/td[%i]"
      table_rows.each_with_index do |row, index|
        row.each_with_index do |value, column|
          expect(find(:xpath, format(xpath_base, index + 1, header_map[column] + 1))).to have_content(value)
        end
      end
    end
  end
end

Lorsque(/^je sélectionne "([^"]*)" dans "([^"]*)"$/) { |option, selector| select option, from: selector }

Lorsque(/^je remplis le champ "([^"]*)" avec "([^"]*)"$/) { |field, value| fill_in field, with: value }
