defmodule AgendaCli do
  alias AgendaCli.Contacts
  alias AgendaCli.Store

  def main(_args \\ []) do
    contacts = Store.load()

    IO.puts("Agenda CLI iniciada. Digite help para ver os comandos.")
    loop(contacts)
  end

  defp loop(contacts) do
    case IO.gets("agenda> ") do
      nil ->
        IO.puts("Encerrando aplicação.")
        :ok

      input ->
        input
        |> String.trim()
        |> handle_command(contacts)
        |> case do
          {:continue, updated_contacts} -> loop(updated_contacts)
          :exit -> IO.puts("Encerrando aplicação.")
        end
    end
  end

  defp handle_command("", contacts), do: {:continue, contacts}

  defp handle_command("help", contacts) do
    print_help()
    {:continue, contacts}
  end

  defp handle_command(input, contacts) do
    case parse_command(input) do
      {:add, flags} -> add_contact(contacts, flags)
      {:edit, id, flags} -> edit_contact(contacts, id, flags)
      {:del, id} -> delete_contact(contacts, id)
      {:show, id} -> show_contact(contacts, id)
      :list -> list_contacts(contacts)
      {:search, criterion} -> search_contacts(contacts, criterion)
      :exit -> :exit
      {:error, message} -> print_error(message, contacts)
    end
  end

  defp parse_command(input) do
    case split_command(input) do
      ["add" | rest] -> {:add, parse_flags(rest)}
      ["edit", id | rest] -> parse_id(id, fn parsed_id -> {:edit, parsed_id, parse_flags(rest)} end)
      ["del", id] -> parse_id(id, fn parsed_id -> {:del, parsed_id} end)
      ["show", id] -> parse_id(id, fn parsed_id -> {:show, parsed_id} end)
      ["list"] -> :list
      ["search" | rest] -> parse_search(rest)
      ["exit"] -> :exit
      [unknown | _] -> {:error, "Comando desconhecido: #{unknown}"}
      [] -> {:error, "Comando vazio."}
    end
  end

  defp split_command(input), do: String.split(input, " ", trim: true)

  defp parse_id(value, callback) do
    case Integer.parse(value) do
      {id, ""} -> callback.(id)
      _ -> {:error, "ID inválido: #{value}"}
    end
  end

  def parse_search(["--name" | value]), do: build_search(:name, value)
  def parse_search(["--phone" | value]), do: build_search(:phone, value)
  def parse_search(["--email" | value]), do: build_search(:email, value)
  def parse_search([]), do: {:error, "Informe uma flag para busca: --name, --phone ou --email."}
  def parse_search([flag | _]), do: {:error, "Flag de busca inválida: #{flag}"}

  defp build_search(_field, []), do: {:error, "Informe um valor para a busca."}

  defp build_search(field, value_parts) do
    value = Enum.join(value_parts, " ")

    if String.contains?(value, "--") do
      {:error, "O comando search aceita apenas uma flag por vez."}
    else
      {:search, {field, value}}
    end
  end

  defp parse_flags(parts), do: parse_flags(parts, %{}, nil, [])

  defp parse_flags([], flags, nil, []), do: flags

  defp parse_flags([], flags, current_flag, buffer) do
    Map.put(flags, current_flag, Enum.reverse(buffer) |> Enum.join(" "))
  end

  defp parse_flags(["--name" | rest], flags, nil, []), do: parse_flags(rest, flags, :name, [])
  defp parse_flags(["--company" | rest], flags, nil, []), do: parse_flags(rest, flags, :company, [])
  defp parse_flags(["--phone" | rest], flags, nil, []), do: parse_flags(rest, flags, :phone, [])
  defp parse_flags(["--email" | rest], flags, nil, []), do: parse_flags(rest, flags, :email, [])

  defp parse_flags([flag = "--" <> _ | rest], flags, current_flag, buffer) do
    updated_flags = Map.put(flags, current_flag, Enum.reverse(buffer) |> Enum.join(" "))

    case flag do
      "--name" -> parse_flags(rest, updated_flags, :name, [])
      "--company" -> parse_flags(rest, updated_flags, :company, [])
      "--phone" -> parse_flags(rest, updated_flags, :phone, [])
      "--email" -> parse_flags(rest, updated_flags, :email, [])
      _ -> Map.put(updated_flags, :invalid_flag, flag)
    end
  end

  defp parse_flags([value | rest], flags, current_flag, buffer) when not is_nil(current_flag) do
    parse_flags(rest, flags, current_flag, [value | buffer])
  end

  defp parse_flags([value | _rest], _flags, nil, []), do: %{invalid_value: value}

  defp add_contact(contacts, flags) do
    with :ok <- validate_flags(flags, [:name, :company, :phone, :email]),
         :ok <- require_flags(flags, [:name, :company, :phone, :email]),
         :ok <- validate_email(flags.email) do
      contact = Contacts.new(flags)
      updated_contacts = Contacts.add(contacts, contact)
      Store.save(updated_contacts)
      IO.puts("Contato adicionado com sucesso. ID: #{contact.id}")
      {:continue, updated_contacts}
    else
      {:error, message} -> print_error(message, contacts)
    end
  end

  defp edit_contact(contacts, id, flags) do
    with :ok <- validate_flags(flags, [:name, :company, :phone, :email]),
         :ok <- require_at_least_one_flag(flags),
         :ok <- validate_optional_email(flags) do
      case Contacts.edit(contacts, id, flags) do
        {:ok, updated_contacts} ->
          Store.save(updated_contacts)
          IO.puts("Contato editado com sucesso.")
          {:continue, updated_contacts}

        {:error, message} ->
          print_error(message, contacts)
      end
    else
      {:error, message} -> print_error(message, contacts)
    end
  end

  defp delete_contact(contacts, id) do
    case Contacts.delete(contacts, id) do
      {:ok, updated_contacts} ->
        Store.save(updated_contacts)
        IO.puts("Contato removido com sucesso.")
        {:continue, updated_contacts}

      {:error, message} ->
        print_error(message, contacts)
    end
  end

  defp show_contact(contacts, id) do
    case Contacts.find_by_id(contacts, id) do
      nil -> IO.puts("Contato não encontrado.")
      contact -> print_contact(contact)
    end

    {:continue, contacts}
  end

  defp list_contacts(contacts) do
    contacts
    |> Enum.sort_by(& &1.id)
    |> case do
      [] -> IO.puts("Nenhum contato cadastrado.")
      sorted_contacts -> Enum.each(sorted_contacts, &print_contact_summary/1)
    end

    {:continue, contacts}
  end

  defp search_contacts(contacts, criterion) do
    contacts
    |> Contacts.search(criterion)
    |> case do
      [] -> IO.puts("Nenhum contato encontrado.")
      results -> Enum.each(results, &print_contact/1)
    end

    {:continue, contacts}
  end

  defp validate_flags(%{invalid_flag: flag}, _allowed), do: {:error, "Flag inválida: #{flag}"}
  defp validate_flags(%{invalid_value: value}, _allowed), do: {:error, "Valor sem flag: #{value}"}

  defp validate_flags(flags, allowed) do
    invalid = flags |> Map.keys() |> Enum.find(&(&1 not in allowed))

    case invalid do
      nil -> :ok
      flag -> {:error, "Flag inválida: #{inspect(flag)}"}
    end
  end

  defp require_flags(flags, required) do
    missing = Enum.filter(required, fn field -> blank?(Map.get(flags, field)) end)

    case missing do
      [] -> :ok
      fields -> {:error, "Campos obrigatórios ausentes: #{Enum.join(fields, ", ")}"}
    end
  end

  defp require_at_least_one_flag(flags) do
    if map_size(flags) > 0 do
      :ok
    else
      {:error, "Informe ao menos um campo para editar."}
    end
  end

  defp validate_optional_email(%{email: email}), do: validate_email(email)
  defp validate_optional_email(_flags), do: :ok

  defp validate_email(email) do
    if Regex.match?(~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/, email) do
      :ok
    else
      {:error, "E-mail inválido."}
    end
  end

  defp blank?(value), do: is_nil(value) or String.trim(to_string(value)) == ""

  defp print_contact(contact) do
    IO.puts("""
    ID: #{contact.id}
    Nome: #{contact.name}
    Empresa: #{contact.company}
    Telefone: #{contact.phone}
    E-mail: #{contact.email}
    """)
  end

  defp print_contact_summary(contact) do
    IO.puts("#{contact.id} | #{contact.name} | #{contact.company} | #{contact.phone} | #{contact.email}")
  end

  defp print_help do
    IO.puts("""
    Comandos disponíveis:

      add --name Ana Lima --company Acme --phone 85912345678 --email ana.lima@acme.com
      edit <id> --phone 85912345678
      edit <id> --email novo.email@acme.com
      edit <id> --name Ana Silva --company Acme LTDA
      del <id>
      show <id>
      list
      search --name Ana
      search --phone 85
      search --email gmail
      exit
    """)
  end

  defp print_error(message, contacts) do
    IO.puts("Erro: #{message}")
    {:continue, contacts}
  end
end