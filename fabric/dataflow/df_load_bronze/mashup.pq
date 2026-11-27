section Section1;
[DataDestinations = {[Definition = [Kind = "Reference", QueryName = "RAW_SALES_DataDestination", IsNewTarget = true], Settings = [Kind = "Automatic", TypeSettings = [Kind = "Table"]]]}]
shared RAW_SALES = let
  Source = Lakehouse.Contents([]),
  #"Navigation workspace" = Source{[workspaceId = "59159579-b29b-4108-94c7-fe4c9536f3f8"]}[Data],
  #"Navigation lakehouse" = #"Navigation workspace"{[lakehouseId = "60771a8c-defb-4116-bf6a-8f8f36f98e69"]}[Data],
  #"Navigation files" = #"Navigation lakehouse"{[Id = "Files", ItemKind = "Folder"]}[Data],
  #"Navigation csv" = #"Navigation files"{[Name = "sales_data.csv"]}[Content],
  #"Imported CSV" = Csv.Document(#"Navigation csv", [Delimiter = ",", Columns = 21, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
  #"Promoted headers" = Table.PromoteHeaders(#"Imported CSV", [PromoteAllScalars = true]),
  #"Changed column type" = Table.TransformColumnTypes(#"Promoted headers", {{"Row ID", Int64.Type}, {"Order ID", type text}, {"Order Date", type text}, {"Ship Date", type text}, {"Ship Mode", type text}, {"Customer ID", type text}, {"Customer Name", type text}, {"Segment", type text}, {"Country", type text}, {"City", type text}, {"State", type text}, {"Postal Code", Int64.Type}, {"Region", type text}, {"Product ID", type text}, {"Category", type text}, {"Sub-Category", type text}, {"Product Name", type text}, {"Sales", type number}, {"Quantity", Int64.Type}, {"Discount", type number}, {"Profit", type number}})
in
  #"Changed column type";
shared RAW_SALES_DataDestination = let
  Pattern = Lakehouse.Contents([CreateNavigationProperties = false, EnableFolding = false]),
  Navigation_1 = Pattern{[workspaceId = "59159579-b29b-4108-94c7-fe4c9536f3f8"]}[Data],
  Navigation_2 = Navigation_1{[lakehouseId = "60771a8c-defb-4116-bf6a-8f8f36f98e69"]}[Data],
  TableNavigation = Navigation_2{[Id = "RAW_SALES", ItemKind = "Table"]}?[Data]?
in
  TableNavigation;
