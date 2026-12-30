import Foundation

// Golden row for SchemaV7 (V7 points at the live model classes, D-04).
// Paste only entries printed by SchemaGoldenHashTests; see GoldenSchemaTable.swift.

extension GoldenSchemaTable {

    static let v7: [GoldenSchemaRow] = [
        GoldenSchemaRow(
            name: "SchemaV7",
            identifier: "7.0.0",
            structural: #"""
            entity ConsumptionEvent unique=[] index=[]
              A abv type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A category type=DrinkCategory opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[category:String:true]
              A consumptionDate type=Date opt=false orig=timestamp hm=- unique=false transf=false codable=false opts=[]
              A creationDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A customName type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A enteredUnit type=Optional<UnitSystem> opt=true orig= hm=- unique=false transf=false codable=false opts=[] composite=[enteredUnit:String:true]
              A healthKitUUID type=Optional<UUID> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A notes type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A price type=Optional<Double> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A priceCurrency type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A quantity type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              R template dest=DrinkTemplate delete=nullify inv=events toOne=true min=- max=- orig=template hm=-
              A timeZoneIdentifier type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A volumeMl type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            entity DrinkTemplate unique=[] index=[]
              A abv type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A category type=DrinkCategory opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[category:String:true]
              A defaultVolumeMl type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              R events dest=ConsumptionEvent delete=nullify inv=template toOne=false min=0 max=0 orig= hm=-
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A isArchived type=Bool opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A name type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A notes type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A price type=Optional<Double> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A priceCurrency type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            entity UserProfile unique=[] index=[]
              A abvPrecisionPermille type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A alcoholUnit type=AlcoholUnit opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[alcoholUnit:String:true]
              A biologicalSex type=BiologicalSex opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[biologicalSex:String:true]
              A bodyWeightKg type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A currency type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A guidelineChoice type=GuidelineChoice opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[guidelineChoice:String:true]
              A hiddenTypesRaw type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A id type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A showsRecent type=Bool opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A templateLayoutRaw type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A unitSystem type=UnitSystem opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[unitSystem:String:true]
              A weeklyGoalGrams type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            """#,
            entityHashes: [
                "ConsumptionEvent": "29be8ce138b779290481d529b0b0af6a4d1334a8b926eef3d329532c37f4b7ff",
                "DrinkTemplate": "89d3b5f8138ac9efb3fbbee1d36c46d2fab86938237572f62b8fea92e763d6df",
                "UserProfile": "a4b48ead55d8d1e58090fe7d6f31d2980bf02834c99d2bb042bed13368974058",
            ],
            digest: "4lbNXlHS3blYGLUa/yjlmZWbW2RcJZocQHzQVG3g+YBQAoI50QzuAX/tQQiTWoXN1S1e/DZN3dOwxC440UrDgA==",
            hashesVersion: 3,
            frameworkVersion: 1635
        ),
    ]
}
