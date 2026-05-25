/// 计算分组汇总
/// data_json: 原始数据数组 JSON
/// dims_json:  分组维度字段名数组 JSON
/// sums_json:  汇总字段名数组 JSON
pub fn group_and_sum(data_json : String, dims_json : String, sums_json : String) -> String {
  // 安全解析 JSON
  let data : Array[Json] = try {
    match @json.parse(data_json) {
      Json::Array(arr) => arr
      _ => []
    }
  } catch {
    _ => []
  }

  let dims : Array[String] = try {
    match @json.parse(dims_json) {
      Json::Array(arr) => arr.map(fn(j) {
        match j {
          Json::String(s) => s
          _ => ""
        }
      })
      _ => []
    }
  } catch {
    _ => []
  }

  let sums : Array[String] = try {
    match @json.parse(sums_json) {
      Json::Array(arr) => arr.map(fn(j) {
        match j {
          Json::String(s) => s
          _ => ""
        }
      })
      _ => []
    }
  } catch {
    _ => []
  }

  // 用可变 HashMap 分组（值用 Array[Json]）
  let groups : @hashmap.HashMap[String, Array[Json]] = @hashmap.new(capacity=64)

  data.each(fn(item) {
    let obj : Map[String, Json] = match item {
      Json::Object(m) => m
      _ => Map([], capacity=16)
    }

    let key_parts : Array[String] = []
    dims.each(fn(dim) {
      let val = obj.get(dim).unwrap_or(Json::null())
      let part = match val {
        Json::String(s) => s
        _ => val.to_string()
      }
      key_parts.push(part)
    })
    let key = key_parts.join("|")

    // 取出或创建对应的 Array，然后 push 当前 item
    let group_arr = match groups.get(key) {
      Some(arr) => arr
      None => {
        let arr = [] // 内置空 Array[Json]
        groups.set(key, arr)
        arr
      }
    }
    group_arr.push(item) // 原地追加，不用 + [item]
  })

  // 过滤 + 汇总
  let results : Array[Json] = []

  groups.each(fn(key, group_arr) {
    if group_arr.length() <= 1 { return }

    let first_obj : Map[String, Json] = match group_arr[0] {
      Json::Object(m) => m
      _ => Map([], capacity=16)
    }

    let result_map : Map[String, Json] = Map([], capacity=16)

    // 复制维度字段
    dims.each(fn(dim) {
      result_map.set(dim, first_obj.get(dim).unwrap_or(Json::null()))
    })

    // 计算汇总字段
    sums.each(fn(field) {
      let mut sum : Double = 0.0
      group_arr.each(fn(g_item) {
        let obj : Map[String, Json] = match g_item {
          Json::Object(m) => m
          _ => Map([], capacity=16)
        }
        let val = obj.get(field).unwrap_or(Json::null())
        match val {
          Json::Number(d, ..) => sum = sum + d
          _ => ()
        }
      })
      result_map.set(field, Json::number(sum))
    })

    results.push(Json::object(result_map))
  })

  // 返回 JSON 字符串
  Json::array(results).stringify()
}
