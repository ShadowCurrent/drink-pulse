import Foundation

// Golden row for SchemaV6 (V6 points at the live model classes, D-04).
// Paste only entries printed by SchemaGoldenHashTests; see GoldenSchemaTable.swift.

extension GoldenSchemaTable {

    static let v6: [GoldenSchemaRow] = [
        GoldenSchemaRow(
            name: "SchemaV6",
            identifier: "6.0.0",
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
              A colorHex type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A defaultVolumeMl type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              R events dest=ConsumptionEvent delete=nullify inv=template toOne=false min=0 max=0 orig= hm=-
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A isArchived type=Bool opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A isFavorite type=Bool opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A name type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            entity UserProfile unique=[] index=[]
              A abvPrecisionPermille type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A alcoholUnit type=AlcoholUnit opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[alcoholUnit:String:true]
              A biologicalSex type=BiologicalSex opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[biologicalSex:String:true]
              A bodyWeightKg type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A currency type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A guidelineChoice type=GuidelineChoice opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[guidelineChoice:String:true]
              A id type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A unitSystem type=UnitSystem opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[unitSystem:String:true]
              A weeklyGoalGrams type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            """#,
            entityHashes: [
                "ConsumptionEvent": "29be8ce138b779290481d529b0b0af6a4d1334a8b926eef3d329532c37f4b7ff",
                "DrinkTemplate": "6110798635acc01119cbebdd653c403621c982effe2efa7e2b401c75e2f10da6",
                "UserProfile": "bd44d09ec2d83733307d0fbb7c27e51059ada9590a15e85b61502d759f10b75f",
            ],
            digest: "Fe1gDyFP6O/M5Ts9h5dS1UGF6Pt/+a4mXSOftgkhPUH71XJvbMOd+YMmDJRIONzpBNPTfqT8MDBIP4oAhhTJ9A==",
            hashesVersion: 3,
            frameworkVersion: 1635
        ),
    ]
}
