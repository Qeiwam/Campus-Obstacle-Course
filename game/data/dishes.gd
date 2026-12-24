extends RefCounted
# Name, price, satiety, mood, grams, rarity, base colour, garnish, shape.
const LIST = [
    ["红烧肉",12,40,10,200,3,"a94129","f4b969","pork"],
    ["糖醋里脊",10,36,9,200,2,"d65c25","ffbf4b","strips"],
    ["宫保鸡丁",9,34,8,210,2,"c97831","87aa45","cubes"],
    ["土豆牛腩",13,44,10,240,3,"874322","efb74d","cubes"],
    ["鱼香肉丝",8,32,7,190,2,"c86739","7e9d39","strips"],
    ["辣子鸡",11,36,10,190,3,"c54326","e99136","cubes"],
    ["番茄炒蛋",5,28,6,180,1,"ffc843","e05938","cubes"],
    ["青椒肉丝",7,30,7,190,2,"73a542","b96d43","strips"],
    ["麻婆豆腐",5,28,6,230,1,"edbd88","bf4223","tofu"],
    ["清炒时蔬",3,20,5,190,1,"39865b","8bbc3e","leaves"],
    ["热干面",6,34,8,290,2,"c37535","ffe1a3","noodles"],
    ["牛肉面",12,46,10,360,3,"9e522d","fed183","noodles"],
    ["炒饭",8,38,7,320,1,"e6ab54","ffdf8b","rice"],
    ["包子",3,24,5,130,1,"efcc96","fff6d9","bun"],
    ["鸡腿",7,30,9,160,2,"b85525","f9ac40","drum"],
    ["米饭",1,18,2,170,1,"e9d7b6","fffef0","rice"]
]
const RARITY = ["","家常","人气","招牌"]

static func get_item(which: int) -> Dictionary:
    var row: Array = LIST[which]
    return {"name":row[0],"price":row[1],"hunger":row[2],"mood":row[3],
        "grams":row[4],"rarity":RARITY[row[5]],"color":Color(row[6]),"garnish":Color(row[7]),"shape":row[8]}
