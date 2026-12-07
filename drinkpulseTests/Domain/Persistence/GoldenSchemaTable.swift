import Foundation

// Golden fingerprints of every shipped schema version (Phase 12 D-02 to D-05, FOUND-03).
//
// Regenerate only on purpose, by pasting the entry printed by SchemaGoldenHashTests.
// Never regenerate on a structural change (that is an amendment). No test writes this file.

nonisolated enum GoldenSchemaTable {

    static let rows: [GoldenSchemaRow] = v1toV3 + v4toV5

    static let v1toV3: [GoldenSchemaRow] = [
        GoldenSchemaRow(
            name: "SchemaV1",
            identifier: "1.0.0",
            structural: #"""
            entity ConsumptionEvent unique=[] index=[]
              A abv type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A category type=DrinkCategory opt=false orig= hm=- unique=false transf=false codable=false opts=0 composite=[category:String:true]
              A customName type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=0
              A enteredUnit type=Optional<UnitSystem> opt=true orig= hm=- unique=false transf=false codable=false opts=0 composite=[enteredUnit:String:true]
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A name type=String opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A notes type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=0
              A price type=Optional<Double> opt=true orig= hm=- unique=false transf=false codable=false opts=0
              A priceCurrency type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=0
              A quantity type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=0
              R template dest=DrinkTemplate delete=nullify inv=events toOne=true min=- max=- orig=template hm=-
              A timestamp type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A volumeMl type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0
            entity DrinkTemplate unique=[] index=[]
              A abv type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A category type=DrinkCategory opt=false orig= hm=- unique=false transf=false codable=false opts=0 composite=[category:String:true]
              A colorHex type=String opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A defaultVolumeMl type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0
              R events dest=ConsumptionEvent delete=nullify inv=template toOne=false min=0 max=0 orig= hm=-
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A isArchived type=Bool opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A isFavorite type=Bool opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A name type=String opt=false orig= hm=- unique=false transf=false codable=false opts=0
            entity UserProfile unique=[[id]] index=[]
              A abvPrecisionPermille type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A alcoholUnit type=AlcoholUnit opt=false orig= hm=- unique=false transf=false codable=false opts=0 composite=[alcoholUnit:String:true]
              A biologicalSex type=BiologicalSex opt=false orig= hm=- unique=false transf=false codable=false opts=0 composite=[biologicalSex:String:true]
              A bodyWeightKg type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A currency type=String opt=false orig= hm=- unique=false transf=false codable=false opts=0
              A dateOfBirth type=Optional<Date> opt=true orig= hm=- unique=false transf=false codable=false opts=0
              A guidelineChoice type=GuidelineChoice opt=false orig= hm=- unique=false transf=false codable=false opts=0 composite=[guidelineChoice:String:true]
              A id type=String opt=false orig= hm=- unique=true transf=false codable=false opts=1
              A unitSystem type=UnitSystem opt=false orig= hm=- unique=false transf=false codable=false opts=0 composite=[unitSystem:String:true]
              A weeklyGoalGrams type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0
            """#,
            entityHashes: [
                "ConsumptionEvent": "52ccd1673ef4cb010199db256dd2f8e6440821a968f22cf6446e08e91d6e4e30",
                "DrinkTemplate": "149df4c3063d232c73a4bdefe24fa692ddc6b573c51da115bbab6d7aab9d05c0",
                "UserProfile": "da5990eac8af11e6bdab6d0b42dad7ae9f73c268f718c11109a5dfcca8185ab7",
            ],
            digest: "Zq28yPJNlnBTn9xuH7hPnwZKKiIGe36kGSSq4dTSb3K5zJjK91F7yWcnhIW6GbIgY2Fnrbquy+oTBKyNqDmIjQ==",
            hashesVersion: 3,
            frameworkVersion: 1634
        ),
    ]

    static let v4toV5: [GoldenSchemaRow] = []
}
