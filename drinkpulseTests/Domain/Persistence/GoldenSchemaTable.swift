import Foundation

// Golden fingerprints of every shipped schema version (Phase 12 D-02 to D-05, FOUND-03).
//
// Regenerate only on purpose, by pasting the entry printed by SchemaGoldenHashTests.
// Never regenerate on a structural change (that is an amendment). No test writes this file.

nonisolated enum GoldenSchemaTable {

    // A new schema version appends its row in a new file without editing existing rows. These store
    // digests are the candidate "known schemas" list for the Phase 14 classifier: production
    // stores always carry identifier 1.0.0, so only the hashes identify a version.
    static let rows: [GoldenSchemaRow] = v1toV3 + v4toV5 + v6 + v7

    static let v1toV3: [GoldenSchemaRow] = [
        GoldenSchemaRow(
            name: "SchemaV1",
            identifier: "1.0.0",
            structural: #"""
            entity ConsumptionEvent unique=[] index=[]
              A abv type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A category type=DrinkCategory opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[category:String:true]
              A customName type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A enteredUnit type=Optional<UnitSystem> opt=true orig= hm=- unique=false transf=false codable=false opts=[] composite=[enteredUnit:String:true]
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A name type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A notes type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A price type=Optional<Double> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A priceCurrency type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A quantity type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              R template dest=DrinkTemplate delete=nullify inv=events toOne=true min=- max=- orig=template hm=-
              A timestamp type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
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
              A name type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            entity UserProfile unique=[[id]] index=[]
              A abvPrecisionPermille type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A alcoholUnit type=AlcoholUnit opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[alcoholUnit:String:true]
              A biologicalSex type=BiologicalSex opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[biologicalSex:String:true]
              A bodyWeightKg type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A currency type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A dateOfBirth type=Optional<Date> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A guidelineChoice type=GuidelineChoice opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[guidelineChoice:String:true]
              A id type=String opt=false orig= hm=- unique=true transf=false codable=false opts=[unique]
              A unitSystem type=UnitSystem opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[unitSystem:String:true]
              A weeklyGoalGrams type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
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
        GoldenSchemaRow(
            name: "SchemaV2",
            identifier: "2.0.0",
            structural: #"""
            entity ConsumptionEvent unique=[] index=[]
              A abv type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A category type=DrinkCategory opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[category:String:true]
              A customName type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A enteredUnit type=Optional<UnitSystem> opt=true orig= hm=- unique=false transf=false codable=false opts=[] composite=[enteredUnit:String:true]
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A notes type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A price type=Optional<Double> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A priceCurrency type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A quantity type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              R template dest=DrinkTemplate delete=nullify inv=events toOne=true min=- max=- orig=template hm=-
              A timestamp type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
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
              A dateOfBirth type=Optional<Date> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A guidelineChoice type=GuidelineChoice opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[guidelineChoice:String:true]
              A id type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A unitSystem type=UnitSystem opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[unitSystem:String:true]
              A weeklyGoalGrams type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            """#,
            entityHashes: [
                "ConsumptionEvent": "039c2cdcde85a5eba9d30f0ebd4f2194da2c6ec8a0c382a39fd76b21757101a9",
                "DrinkTemplate": "6110798635acc01119cbebdd653c403621c982effe2efa7e2b401c75e2f10da6",
                "UserProfile": "8a4c9ab028e9ef53d5fd28ddb036ee18e39a81b0467cbcd1692b90eede3cc32d",
            ],
            digest: "jnDNw3sNbdmviGFkqzZPoPTaBgMh98VAzLe8fMxgczHHnh06srj2GjWbNGL0iue5tnT/EoFEqU04B4c4UtGyWA==",
            hashesVersion: 3,
            frameworkVersion: 1634
        ),
        GoldenSchemaRow(
            name: "SchemaV3",
            identifier: "3.0.0",
            structural: #"""
            entity ConsumptionEvent unique=[] index=[]
              A abv type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A category type=DrinkCategory opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[category:String:true]
              A consumptionDate type=Date opt=false orig=timestamp hm=- unique=false transf=false codable=false opts=[]
              A creationDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A customName type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A enteredUnit type=Optional<UnitSystem> opt=true orig= hm=- unique=false transf=false codable=false opts=[] composite=[enteredUnit:String:true]
              A icon type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A notes type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A price type=Optional<Double> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A priceCurrency type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A quantity type=Int opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              R template dest=DrinkTemplate delete=nullify inv=events toOne=true min=- max=- orig=template hm=-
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
              A dateOfBirth type=Optional<Date> opt=true orig= hm=- unique=false transf=false codable=false opts=[]
              A guidelineChoice type=GuidelineChoice opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[guidelineChoice:String:true]
              A id type=String opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A modifiedDate type=Date opt=false orig= hm=- unique=false transf=false codable=false opts=[]
              A unitSystem type=UnitSystem opt=false orig= hm=- unique=false transf=false codable=false opts=[] composite=[unitSystem:String:true]
              A weeklyGoalGrams type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=[]
            """#,
            entityHashes: [
                "ConsumptionEvent": "65dc4d82f134f2aa9d69bb18f671c88dbfe1cb5e0a9a8e6c02d939ea2b7dc1a2",
                "DrinkTemplate": "6110798635acc01119cbebdd653c403621c982effe2efa7e2b401c75e2f10da6",
                "UserProfile": "8a4c9ab028e9ef53d5fd28ddb036ee18e39a81b0467cbcd1692b90eede3cc32d",
            ],
            digest: "J2+LzC5eQl8R/rwXiIDlLQ0Zg2Lgrk1u/UUd3MCA3WJLTeOeF+eYPLQU6JhYjz/cuYXp8Z4s9wlh6tGoab9FDg==",
            hashesVersion: 3,
            frameworkVersion: 1634
        ),
    ]
}
