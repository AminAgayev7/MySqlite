require "readline"
require_relative "./my_sqlite"

while line = Readline.readline("my_sqlite_cli> ", true)
  command = line.strip
  if command.nil? || command.downcase == "quit"
    break
  end
  if command.empty?
    next
  end

  cmd_up = command.upcase

  begin
    case
    when cmd_up.start_with?("SELECT")
      select_match = command.match(/SELECT\s+(.+?)\s+FROM\s+(\w+)/i)
      if select_match
        columns = select_match[1].strip #name, age
        table = select_match[2].strip #students
        request = MySqliteRequest.new.from("#{table}.csv")

        if columns != "*"
          cols = columns.split(",").map() do |col|
            col.strip() #[name, age]
          end
          request = request.select(cols) #obj with select_columns = [name, age]
        else
          request = request.select("*")
        end
        where_match = command.match(/WHERE\s+(\w+)\s*=\s*'([^']+)'/i)

        if where_match
          request = request.where(where_match[1], where_match[2]) #obj with @where_condition = {name: 'name', value: 'Amin'}
        end

        result = request.run

        result.each do |row|
          puts row.values.join("|")
        end
      end
    when cmd_up.start_with?("INSERT")
      insert_match = command.match(/INTO\s+(\w+)\s+VALUES\s*\((.+)\)/i)
      if insert_match
        table = insert_match[1]
        values = insert_match[2] #Amin Aghayev
        request = MySqliteRequest.new.insert("#{table}.csv") #obj with table_name

        data = {}

        values.each_with_index do |val, i|
          data["col#{i + 1}"] = val
        end
        request = request.values(data) #obj with insert_data
        request.run
        puts "1 row inserted"
      end
    when cmd_up.start_with?("UPDATE")
      update_match = command.match(/UPDATE\s+(\w+)\s+SET\s+(.+?)(\s+WHERE\s+(.+))?$/i)
      if update_match
        table = update_match[1].strip
        set_part = update_match[2].strip #SET ContactName = 'Alfred Schmidt', City= 'Frankfurt'
        where_part = update_match[4]
        data = {}
        set_part.split(",").map do |pair|
          parts = pair.split("=").map do |item| #[ContactName, 'Alfred Schmidt'] k = ContactName v = 'Alfred Schmidt' v = 
            item.strip
          end
          k = parts[0]
          v = parts[1]
          v = v.delete_prefix("'").delete_suffix("'")
          data[k] = v
        end


        request = MySqliteRequest.new.update("#{table}.csv").set(data) #obj with update_data and table_name

        if where_part
          where_match = where_part.match(/(\w+)\s*=\s*'([^']+)'/)
          if where_match
            request = request.where(where_match[1], where_match[2]) #obj with where_condition
          end
        end

        request.run
        puts "1 row updated"
      end
    when cmd_up.start_with?("DELETE")
      delete_match = command.match(/FROM\s+(\w+)(\s+WHERE\s+(.+))?/i)
      if delete_match
        table = delete_match[1].strip
        where_part = delete_match[3]

        request = MySqliteRequest.new.delete.from("#{table}.csv") #obj with delete_flag and table_name

        if where_part
          where_match = where_part.match(/(\w+)\s*=\s*'([^']+)'/)
          if where_match
            request = request.where(where_match[1], where_match[2])#obj with delete_flag, table_name, where_condition
          end
        end

        request.run
        puts "Rows deleted"
      end
    else
      puts "Unknown or unsupported command"
    end
  rescue => e
    puts "Error: #{e.message}"
  end
end

puts "CLI closed"
