defmodule AgendaCli.Contacts do
  defstruct [:id, :name, :company, :phone, :email]

  @type t :: %__MODULE__{
          id: integer(),
          name: String.t(),
          company: String.t(),
          phone: String.t(),
          email: String.t()
        }

  def new(attrs) do
    %__MODULE__{
      id: System.system_time(:millisecond),
      name: Map.fetch!(attrs, :name),
      company: Map.fetch!(attrs, :company),
      phone: Map.fetch!(attrs, :phone),
      email: Map.fetch!(attrs, :email)
    }
  end

  def add(contacts, contact), do: [contact | contacts]

  def find_by_id(contacts, id) do
    Enum.find(contacts, &(&1.id == id))
  end

  def edit(contacts, id, attrs) do
    if Enum.any?(contacts, &(&1.id == id)) do
      updated_contacts =
        contacts
        |> Enum.map(fn
          %{id: ^id} = contact -> update_contact(contact, attrs)
          contact -> contact
        end)

      {:ok, updated_contacts}
    else
      {:error, "Contato não encontrado."}
    end
  end

  def delete(contacts, id) do
    if Enum.any?(contacts, &(&1.id == id)) do
      updated_contacts = Enum.reject(contacts, &(&1.id == id))
      {:ok, updated_contacts}
    else
      {:error, "Contato não encontrado."}
    end
  end

  def search(contacts, {field, value}) when field in [:name, :phone, :email] do
    normalized_value = normalize(value)

    contacts
    |> Enum.filter(fn contact ->
      contact
      |> Map.get(field)
      |> normalize()
      |> String.contains?(normalized_value)
    end)
    |> Enum.sort_by(& &1.id)
  end

  defp update_contact(contact, attrs) do
    attrs
    |> Enum.reduce(contact, fn {field, value}, acc ->
      Map.put(acc, field, value)
    end)
  end

  defp normalize(value) do
    value
    |> to_string()
    |> String.downcase()
  end
end