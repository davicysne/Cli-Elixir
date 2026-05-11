defmodule AgendaCli.Store do
  alias AgendaCli.Contacts

  @file_path "contacts.json"

  def load do
    case File.read(@file_path) do
      {:ok, content} -> decode_contacts(content)
      {:error, :enoent} -> []
      {:error, _reason} -> []
    end
  end

  def save(contacts) do
    contacts
    |> Enum.sort_by(& &1.id)
    |> Enum.map(&Map.from_struct/1)
    |> Jason.encode!(pretty: true)
    |> then(&File.write!(@file_path, &1))
  end

  defp decode_contacts(content) do
    content
    |> Jason.decode!()
    |> Enum.map(&to_contact/1)
  rescue
    Jason.DecodeError -> []
  end

  defp to_contact(map) do
    %Contacts{
      id: map["id"],
      name: map["name"],
      company: map["company"],
      phone: map["phone"],
      email: map["email"]
    }
  end
end