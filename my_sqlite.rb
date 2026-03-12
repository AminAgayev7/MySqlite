

class MySqliteRequest
    attr_accessor :table_name, :select_columns, :where_condition, :join_info, :order_info, :insert_data, :update_data, :delete_flag

    def initialize
        @table_name = nil
        @select_columns = nil
        @where_condition = nil
        @join_info = nil
        @order_info = nil
        @insert_data = nil
        @update_data = nil
        @delete_flag = false
    end


    def from(table_name)
        @table_name = table_name
        return self
    end

    def select(columns)
        if columns == '*' || columns.nil?
            @select_columns = nil
        else
            if columns.is_a?(Array)
                @select_columns = columns #[name, age]
            else
                @select_columns = [columns]
            end
        end
        return self
    end

    def where(column, value)
        @where_condition = { column: column, value: value }
        return self
    end

    def join(column_a, table_b, column_b)
        @join_info = { column_a: column_a, table_b: table_b, column_b: column_b }
        return self
    end

    def order(direction, column)
        @order_info = { column: column, direction: direction }
        return self
    end

    def insert(table_name)
        @table_name = table_name
        return self
    end

    def values(data)
        @insert_data = data
        return self
    end

    def update(table_name)
        @table_name = table_name
        return self
    end

    def set(data)
        @update_data = data
        return self
    end

    def delete
        @delete_flag = true
        return self
    end


    def run
        if @insert_data
            return run_insert
        elsif @update_data
            return run_update
        elsif @delete_flag
            return run_delete
        else
            return run_select
        end
    end


    def run_select

        rows = []
        CSV.read(@table_name, headers: true).each do |row|
            rows << row.to_hash
        end


        if @where_condition
            filtered = []
            rows.each do |row|
                if row[@where_condition[:column]] == @where_condition[:value]
                    filtered << row
                end
            end
            rows = filtered
        end


        if @join_info
            join_rows = []
            CSV.read(@join_info[:table_b], headers: true).each do |row|
                join_rows << row.to_hash()
            end

            result_rows = []
            for i in 0...rows.length
                row_a = rows[i]
                for j in 0...join_rows.length
                    row_b = join_rows[j]
                    if row_a[@join_info[:column_a]] == row_b[@join_info[:column_b]]

                        prefixed_b = {}
                        row_b.each do |k, v|
                            prefixed_b["#{@join_info[:table_b]}.#{k}"] = v
                        end
                        result_rows << row_a.merge(prefixed_b)
                    end
                end
            end
            rows = result_rows
        end


        if @order_info
            column_name = @order_info[:column]
            rows.sort_by! do |row|
                row[column_name]
            end
            if @order_info[:direction].to_s.downcase == 'desc'
                rows.reverse!
            end
        end



        if @select_columns
            new_rows = []
            for i in 0...rows.length
                row = rows[i]
                new_row = {}
                for k in @select_columns
                    if row.key?(k)
                        new_row[k] = row[k]
                    end
                end
                new_rows << new_row
            end
            rows = new_rows
        end

        return rows
    end


    def run_insert
        csv = []
        CSV.read(@table_name, headers: true).each do |row|
            csv << row.to_hash
        end

        max_id = 0
        for i in 0...csv.length
            val = csv[i]["id"].to_i
            if val > max_id
                max_id = val
            end
        end

        new_row = @insert_data.merge("id" => (max_id + 1).to_s)
        csv << new_row

        CSV.open(@table_name, "w") do |f|
            if csv.length > 0
                f << csv[0].keys
                for i in 0...csv.length
                    f << csv[i].values
                end
            end
        end

        return "Inserted: #{new_row}"
    end


    def run_update
        rows = []
        CSV.read(@table_name, headers: true).each do |row|
            rows << row.to_hash()
        end

        for i in 0...rows.length
            row = rows[i]
            if @where_condition.nil? || row[@where_condition[:column]] == @where_condition[:value]
                @update_data.each do |k, v|
                    row[k] = v
                end
            end
        end

        CSV.open(@table_name, "w") do |f|
            if rows.length > 0
                f << rows[0].keys
                for i in 0...rows.length
                    f << rows[i].values
                end
            end
        end

        return "Updated rows matching condition"
    end


    def run_delete
        rows = []
        CSV.read(@table_name, headers: true).each do |row|
            rows << row.to_hash()
        end

        if @where_condition
            new_rows = []
            for i in 0...rows.length
                row = rows[i]
                if row[@where_condition[:column]] != @where_condition[:value]
                    new_rows << row
                end
            end
            rows = new_rows
        else
            rows = []
        end

        CSV.open(@table_name, "w") do |f|
            if rows.length > 0
                f << rows[0].keys
                for i in 0...rows.length
                    f << rows[i].values
                end
            end
        end

        return "Deleted rows matching condition"
    end
end
